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
/// Keeps the most recently used covers, by song and size: at most [maxEntries], and at most
/// [maxBytes] of them together (the newest one always stays). "No cover" is cached too. Two
/// requests for the same cover while it loads share one load. Without the audio permission a
/// request gives null (the default cover shows) and nothing is cached, so the real cover loads
/// once the permission is granted.
class ArtworkCache {
  ArtworkCache(
    this._library, {
    this.maxEntries = defaultMaxEntries,
    this.maxBytes = defaultMaxBytes,
  }) {
    if (maxEntries <= 0) {
      throw ArgumentError.value(maxEntries, 'maxEntries', 'must be positive');
    }
    if (maxBytes <= 0) throw ArgumentError.value(maxBytes, 'maxBytes', 'must be positive');
  }

  /// Several screens of a long list. Row covers are small JPEGs of a few kB, so 300 of them are
  /// about 2 MB.
  static const int defaultMaxEntries = 300;

  /// For the large covers of Now playing: JPEGs of about 200 kB, so this is about 80 of them
  /// (300 would be about 60 MB).
  static const int defaultMaxBytes = 16 * 1024 * 1024;

  final LibraryService _library;
  final int maxEntries;
  final int maxBytes;

  /// Most recently used last.
  final LinkedHashMap<ArtworkRequest, _Entry> _entries = LinkedHashMap();

  /// The size of all covers held now; one that is still loading counts once it is here.
  int _bytes = 0;

  /// How many covers are held now (finished or still loading).
  int get length => _entries.length;

  /// How many bytes the held covers are together.
  int get bytes => _bytes;

  /// The cover bytes for [mediaStoreId] at [sizePx], or null when the song has no cover or the
  /// audio permission is missing.
  Future<Uint8List?> load(int mediaStoreId, int sizePx) {
    final request = (mediaStoreId: mediaStoreId, sizePx: sizePx);
    final cached = _entries.remove(request);
    if (cached != null) {
      _entries[request] = cached;
      return cached.cover;
    }
    // The entry is stored before the load starts, so a load that fails at once can remove it.
    final loading = Completer<Uint8List?>();
    final entry = _entries[request] = _Entry(loading.future);
    while (_entries.length > maxEntries) {
      _drop(_entries.keys.first);
    }
    _loadFromLibrary(request, entry, loading);
    return loading.future;
  }

  /// Forgets every cover. A widget that shows one keeps it, and one that waits for a cover still
  /// gets it.
  void clear() {
    _entries.clear();
    _bytes = 0;
  }

  /// Forgets the covers of the songs with these MediaStore ids, in every size.
  void forget(Set<int> mediaStoreIds) => _entries.keys
      .where((request) => mediaStoreIds.contains(request.mediaStoreId))
      .toList()
      .forEach(_drop);

  Future<void> _loadFromLibrary(
    ArtworkRequest request,
    _Entry entry,
    Completer<Uint8List?> loading,
  ) async {
    try {
      final cover = await _library.loadArtwork(request.mediaStoreId, request.sizePx);
      _count(request, entry, cover?.length ?? 0);
      loading.complete(cover);
    } on AudioPermissionDeniedException {
      _forget(request, entry);
      loading.complete(null); // The default cover shows; screens that need music access say why.
    } catch (error, stackTrace) {
      _forget(request, entry); // A failed load is tried again next time.
      loading.completeError(error, stackTrace);
    }
  }

  /// Counts the cover that just loaded, and drops the least recently used others that no longer fit.
  void _count(ArtworkRequest request, _Entry entry, int bytes) {
    if (!identical(_entries[request], entry)) return; // Forgotten while it loaded.
    entry.bytes = bytes;
    _bytes += bytes;
    if (_bytes <= maxBytes) return;
    // Covers still loading and "no cover" have no bytes: dropping them would free nothing.
    final others = [
      for (final MapEntry(:key, :value) in _entries.entries)
        if (value.bytes > 0 && !identical(value, entry)) key,
    ];
    for (final other in others) {
      if (_bytes <= maxBytes) return;
      _drop(other);
    }
  }

  /// Removes [request] only if it still holds [entry] (not a newer load after [clear] or [forget]).
  void _forget(ArtworkRequest request, _Entry entry) {
    if (identical(_entries[request], entry)) _drop(request);
  }

  void _drop(ArtworkRequest request) => _bytes -= _entries.remove(request)?.bytes ?? 0;
}

/// A cover held by [ArtworkCache], or still loading for it.
class _Entry {
  _Entry(this.cover);

  final Future<Uint8List?> cover;

  /// 0 until it has loaded, and for a song without a cover.
  int bytes = 0;
}

/// Lets Flutter keep no more decoded covers than [ArtworkCache] keeps covers. Flutter finds a decoded
/// cover by its very list of bytes, so one whose bytes are forgotten can never be shown again. With
/// Flutter's own limit (1,000 pictures) a long list left hundreds of those in memory.
///
/// [decodedCoversMaxBytes] is the limit for large covers: about 12 of Now playing, or 300 of a list
/// (about 0.1 MB each). Pictures on screen stay, whatever the limit.
void limitDecodedCovers(ImageCache decoded) => decoded
  ..maximumSize = ArtworkCache.defaultMaxEntries
  ..maximumSizeBytes = decodedCoversMaxBytes;

const int decodedCoversMaxBytes = 48 * 1024 * 1024;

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
