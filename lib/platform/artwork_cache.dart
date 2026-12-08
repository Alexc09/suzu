import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'audio_permission_denied_exception.dart';
import 'library_service.dart';
import 'providers.dart';

/// One cover request: which song (MediaStore id) at which longest side in pixels.
typedef ArtworkRequest = ({int mediaStoreId, int sizePx});

/// The app's one cover cache, shared by every screen (Home, Library, Styles, Queue, Now
/// playing, the mini player…), so a cover loaded on one screen is not loaded again on the next.
///
/// Keeps the [maxEntries] most recently used covers, by song and size. "No cover" is cached
/// too. Two requests for the same cover while it loads share one load. Only [maxLoading] covers load
/// at once, the newest request first, and a cover no longer on screen is skipped if its turn has not
/// come: each load opens the song's file and shrinks its picture, and a fling passes dozens of rows.
/// Without the audio permission a request gives null (the default cover shows) and nothing is
/// cached, so the real cover loads once the permission is granted.
class ArtworkCache {
  ArtworkCache(
    this._library, {
    this.maxEntries = defaultMaxEntries,
    this.maxLoading = defaultMaxLoading,
  }) {
    if (maxEntries <= 0) {
      throw ArgumentError.value(maxEntries, 'maxEntries', 'must be positive');
    }
  }

  /// About two screens of large covers plus a long list of small row covers (row covers are
  /// small JPEGs of a few kB, so this stays a few MB).
  static const int defaultMaxEntries = 300;

  /// Enough to fill a screen quickly, few enough to leave the processor to the drawing.
  static const int defaultMaxLoading = 4;

  final LibraryService _library;
  final int maxEntries;
  final int maxLoading;

  /// Most recently used last.
  final LinkedHashMap<ArtworkRequest, _CoverLoad> _entries = LinkedHashMap();

  /// Loads whose turn has not come, the next one last.
  final List<_CoverLoad> _waiting = [];
  int _loadingCount = 0;

  /// How many covers are held now (finished or still loading).
  int get length => _entries.length;

  /// The cover bytes for [mediaStoreId] at [sizePx], or null when the song has no cover or the
  /// audio permission is missing.
  Future<Uint8List?> load(int mediaStoreId, int sizePx) {
    final load = _loadOf((mediaStoreId: mediaStoreId, sizePx: sizePx))..isAlwaysWanted = true;
    _startNext();
    return load.cover.future;
  }

  /// Like [load] for a cover on screen. Call `release` when it is gone: a load still waiting is then
  /// skipped, unless something else wants it.
  ({Future<Uint8List?> cover, void Function() release}) show(ArtworkRequest request) {
    final load = _loadOf(request)..shownCount += 1;
    _startNext();
    return (cover: load.cover.future, release: () => _release(load));
  }

  /// The cover's load, new or not, now the most recently used and the next to start.
  _CoverLoad _loadOf(ArtworkRequest request) {
    final load = _entries.remove(request) ?? _CoverLoad(request);
    _entries[request] = load;
    _dropOldest();
    if (!load.hasStarted) {
      _waiting
        ..remove(load)
        ..add(load);
    }
    return load;
  }

  void _release(_CoverLoad load) {
    load.shownCount -= 1;
    if (load.hasStarted || load.isAlwaysWanted || load.shownCount > 0) return;
    _waiting.remove(load);
    _forget(load);
  }

  void _startNext() {
    while (_loadingCount < maxLoading && _waiting.isNotEmpty) {
      final load = _waiting.removeLast()..hasStarted = true;
      _loadingCount += 1;
      unawaited(
        _loadFromLibrary(load).whenComplete(() {
          _loadingCount -= 1;
          _startNext();
        }),
      );
    }
  }

  /// Forgets every cover, for example after a rescan changed the songs.
  void clear() => _entries.clear();

  Future<void> _loadFromLibrary(_CoverLoad load) async {
    final (:mediaStoreId, :sizePx) = load.request;
    try {
      load.cover.complete(await _library.loadArtwork(mediaStoreId, sizePx));
    } on AudioPermissionDeniedException {
      _forget(load);
      load.cover.complete(null); // The default cover shows; screens that need music access say why.
    } catch (error, stackTrace) {
      _forget(load); // A failed load is tried again next time.
      load.cover.completeError(error, stackTrace);
    }
  }

  /// Removes [load] only if it is still the one kept (not a newer load after [clear]).
  void _forget(_CoverLoad load) {
    if (identical(_entries[load.request], load)) _entries.remove(load.request);
  }

  void _dropOldest() {
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }
}

class _CoverLoad {
  _CoverLoad(this.request);

  final ArtworkRequest request;
  final Completer<Uint8List?> cover = Completer();
  bool hasStarted = false;

  /// Asked for with [ArtworkCache.load], which never gives up.
  bool isAlwaysWanted = false;

  /// How many places on screen show it or wait for it.
  int shownCount = 0;
}

/// Lets Flutter keep no more decoded covers than [ArtworkCache] keeps covers. Flutter finds a decoded
/// cover by its very list of bytes, so one whose bytes are forgotten can never be shown again. With
/// Flutter's own limit (1,000 pictures) a long list left hundreds of those in memory.
void limitDecodedCovers(ImageCache decoded) => decoded.maximumSize = ArtworkCache.defaultMaxEntries;

/// The shared cover cache. It lives as long as the app.
final artworkCacheProvider = Provider<ArtworkCache>(
  (ref) => ArtworkCache(ref.watch(libraryServiceProvider)),
);

/// One cover for a widget to watch: `ref.watch(artworkProvider((mediaStoreId: id, sizePx: 96)))`.
/// The widget's copy is freed when it scrolls away; the bytes stay in [ArtworkCache].
final artworkProvider = FutureProvider.autoDispose.family<Uint8List?, ArtworkRequest>((
  ref,
  request,
) {
  final shown = ref.watch(artworkCacheProvider).show(request);
  ref.onDispose(shown.release);
  return shown.cover;
});
