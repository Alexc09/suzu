import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

/// Counts the loads that reach the library.
class _CountingLibrary extends FakeLibraryService {
  _CountingLibrary({super.artworkByMediaStoreId, super.isPermissionGranted = true});

  final List<(int, int)> loads = [];

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) {
    loads.add((mediaStoreId, sizePx));
    return super.loadArtwork(mediaStoreId, sizePx);
  }
}

final _coverA = Uint8List.fromList([1, 2, 3]);
final _coverB = Uint8List.fromList([4, 5, 6]);

void main() {
  test('a cover is loaded once per song and size, and "no cover" is cached too', () async {
    final library = _CountingLibrary(artworkByMediaStoreId: {1: _coverA});
    final cache = ArtworkCache(library);

    expect(await cache.load(1, 96), _coverA);
    expect(await cache.load(1, 96), _coverA);
    expect(await cache.load(1, 512), _coverA);
    expect(await cache.load(2, 96), isNull);
    expect(await cache.load(2, 96), isNull);

    expect(library.loads, [(1, 96), (1, 512), (2, 96)]);
  });

  test('two requests while a cover loads share one load', () async {
    final library = _CountingLibrary(artworkByMediaStoreId: {1: _coverA});
    final cache = ArtworkCache(library);

    final results = await Future.wait([cache.load(1, 96), cache.load(1, 96)]);

    expect(results, [_coverA, _coverA]);
    expect(library.loads, hasLength(1));
  });

  test('keeps only the most recently used covers', () async {
    final library = _CountingLibrary(artworkByMediaStoreId: {1: _coverA, 2: _coverB});
    final cache = ArtworkCache(library, maxEntries: 2);

    await cache.load(1, 96);
    await cache.load(2, 96);
    await cache.load(1, 96); // 1 is now the most recent, so 2 is dropped next.
    await cache.load(3, 96);
    expect(cache.length, 2);

    await cache.load(1, 96);
    await cache.load(2, 96);
    expect(library.loads, [(1, 96), (2, 96), (3, 96), (2, 96)]);
  });

  test('without the permission it gives null and loads the real cover once granted', () async {
    final library = _CountingLibrary(
      artworkByMediaStoreId: {1: _coverA},
      isPermissionGranted: false,
    );
    final cache = ArtworkCache(library);

    expect(await cache.load(1, 96), isNull);
    expect(cache.length, 0);

    library.isPermissionGranted = true;
    expect(await cache.load(1, 96), _coverA);
  });

  test('a failed load is not kept, and clear() forgets every cover', () async {
    final library = _CountingLibrary(artworkByMediaStoreId: {1: _coverA});
    final cache = ArtworkCache(library);

    await expectLater(cache.load(1, 0), throwsArgumentError);
    expect(cache.length, 0);

    await cache.load(1, 96);
    cache.clear();
    await cache.load(1, 96);
    expect(library.loads, [(1, 0), (1, 96), (1, 96)]);
  });

  test('artworkProvider reads through the one shared cache', () async {
    final library = _CountingLibrary(artworkByMediaStoreId: {1: _coverA});
    final container = ProviderContainer(
      overrides: [libraryServiceProvider.overrideWithValue(library)],
    );
    addTearDown(container.dispose);

    const request = (mediaStoreId: 1, sizePx: 96);
    final first = container.listen(artworkProvider(request), (_, _) {});
    expect(await container.read(artworkProvider(request).future), _coverA);
    first.close();
    await Future<void>.delayed(Duration.zero); // lets the autoDispose copy go

    expect(await container.read(artworkProvider(request).future), _coverA);
    expect(library.loads, [(1, 96)]);
  });

  _throwsAtOnceTest();

  test('maxEntries must be positive', () {
    expect(() => ArtworkCache(_CountingLibrary(), maxEntries: 0), throwsArgumentError);
  });
}

/// A library whose cover call throws before returning a future, like a plain (not async) method.
class _ThrowsAtOnceLibrary extends FakeLibraryService {
  _ThrowsAtOnceLibrary() : super(isPermissionGranted: true);

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) =>
      throw StateError('no covers here');
}

void _throwsAtOnceTest() {
  test('a load that throws at once is not kept', () async {
    final cache = ArtworkCache(_ThrowsAtOnceLibrary());
    await expectLater(cache.load(1, 96), throwsStateError);
    expect(cache.length, 0);
  });
}
