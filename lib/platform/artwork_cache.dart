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
/// too. Two requests for the same cover while it loads share one load. Without the audio
/// permission a request gives null (the default cover shows) and nothing is cached, so the real
/// cover loads once the permission is granted.
class ArtworkCache {
  ArtworkCache(this._library, {this.maxEntries = defaultMaxEntries}) {
    if (maxEntries <= 0) {
      throw ArgumentError.value(maxEntries, 'maxEntries', 'must be positive');
    }
  }

  /// About two screens of large covers plus a long list of small row covers (row covers are
  /// small JPEGs of a few kB, so this stays a few MB).
  static const int defaultMaxEntries = 300;

  final LibraryService _library;
  final int maxEntries;

  /// Most recently used last.
  final LinkedHashMap<ArtworkRequest, Future<Uint8List?>> _entries = LinkedHashMap();

  /// How many covers are held now (finished or still loading).
  int get length => _entries.length;

  /// The cover bytes for [mediaStoreId] at [sizePx], or null when the song has no cover or the
  /// audio permission is missing.
  Future<Uint8List?> load(int mediaStoreId, int sizePx) {
    final request = (mediaStoreId: mediaStoreId, sizePx: sizePx);
    final cached = _entries.remove(request);
    if (cached != null) {
      _entries[request] = cached;
      return cached;
    }
    // The entry is stored before the load starts, so a load that fails at once can remove it.
    final loading = Completer<Uint8List?>();
    _entries[request] = loading.future;
    _dropOldest();
    _loadFromLibrary(request, loading);
    return loading.future;
  }

  /// Forgets every cover.
  void clear() => _entries.clear();

  /// Forgets the covers of the songs with these MediaStore ids, in every size.
  void forget(Set<int> mediaStoreIds) =>
      _entries.removeWhere((request, _) => mediaStoreIds.contains(request.mediaStoreId));

  Future<void> _loadFromLibrary(ArtworkRequest request, Completer<Uint8List?> loading) async {
    try {
      loading.complete(await _library.loadArtwork(request.mediaStoreId, request.sizePx));
    } on AudioPermissionDeniedException {
      _forget(request, loading.future);
      loading.complete(null); // The default cover shows; screens that need music access say why.
    } catch (error, stackTrace) {
      _forget(request, loading.future); // A failed load is tried again next time.
      loading.completeError(error, stackTrace);
    }
  }

  /// Removes [request] only if it still holds [future] (not a newer load after [clear] or [forget]).
  void _forget(ArtworkRequest request, Future<Uint8List?> future) {
    if (identical(_entries[request], future)) _entries.remove(request);
  }

  void _dropOldest() {
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }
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
final artworkProvider = FutureProvider.autoDispose.family<Uint8List?, ArtworkRequest>(
  (ref, request) => ref.watch(artworkCacheProvider).load(request.mediaStoreId, request.sizePx),
);

/// After covers changed: forgets those of the songs with [mediaStoreIds], or all of them when null,
/// and has every open screen ask for its covers again. A cover that was not forgotten comes back as
/// the same bytes, so it is neither loaded nor decoded again.
void forgetCachedCovers(Ref ref, {Set<int>? mediaStoreIds}) {
  final cache = ref.read(artworkCacheProvider);
  mediaStoreIds == null ? cache.clear() : cache.forget(mediaStoreIds);
  ref.invalidate(artworkProvider);
}
