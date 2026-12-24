import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

/// A 1x1 picture.
const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

/// A plain picture of [side] by [side] pixels.
Future<Uint8List> _pictureOf(int side) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(const Color(0xFF336699), BlendMode.src);
  final image = await recorder.endRecording().toImage(side, side);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// Its covers arrive when the test says so.
class _SlowLibrary extends FakeLibraryService {
  _SlowLibrary() : super(isPermissionGranted: true);

  final List<int> loads = [];
  final Map<int, Completer<Uint8List?>> _waiting = {};

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) {
    loads.add(mediaStoreId);
    return (_waiting[mediaStoreId] = Completer()).future;
  }

  void arrive(int mediaStoreId) => _waiting[mediaStoreId]!.complete(base64Decode(_png));
}

void main() {
  testWidgets('decoded covers are dropped when their bytes are', (tester) async {
    final decoded = PaintingBinding.instance.imageCache;
    final limitBefore = decoded.maximumSize;
    final bytesBefore = decoded.maximumSizeBytes;
    addTearDown(
      () => decoded
        ..maximumSize = limitBefore
        ..maximumSizeBytes = bytesBefore,
    );
    limitDecodedCovers(decoded);

    const coverCount = ArtworkCache.defaultMaxEntries + 100;
    await tester.runAsync(() async {
      for (var song = 0; song < coverCount; song++) {
        // Each load gives a list of bytes of its own.
        final art = CoverArt(seedKey: '$song', title: 'Song', artworkBytes: base64Decode(_png));
        await tester.pumpWidget(MaterialApp(home: SongCover(art: art, size: 52, radius: 8)));
        final image = tester.widget<Image>(find.byType(Image)).image;
        await precacheImage(image, tester.element(find.byType(Image)));
      }
    });

    expect(decoded.currentSize, ArtworkCache.defaultMaxEntries);
  });

  testWidgets('after many songs in Now playing only the last covers are in memory', (tester) async {
    final decoded = PaintingBinding.instance.imageCache;
    final (count, size) = (decoded.maximumSize, decoded.maximumSizeBytes);
    addTearDown(
      () => decoded
        ..clear()
        ..maximumSize = count
        ..maximumSizeBytes = size,
    );
    limitDecodedCovers(decoded);
    const side = 1024;
    const coverBytes = side * side * 4;
    await tester.runAsync(() async {
      final picture = await _pictureOf(side);
      for (var song = 0; song < 40; song++) {
        await tester.pumpWidget(
          MaterialApp(
            home: SongCover(
              art: CoverArt(
                seedKey: '$song',
                title: 'Song',
                artworkBytes: Uint8List.fromList(picture),
              ),
              size: 360,
              radius: 20,
            ),
          ),
        );
        final image = tester.widget<Image>(find.byType(Image)).image;
        await precacheImage(image, tester.element(find.byType(Image)));
      }
    });
    expect(decoded.currentSizeBytes, lessThanOrEqualTo(decodedCoversMaxBytes));
    expect(decoded.currentSize, decodedCoversMaxBytes ~/ coverBytes);
  });

  testWidgets('low memory while covers show and load: they stay, and new ones arrive', (
    tester,
  ) async {
    final library = _SlowLibrary();
    final container = ProviderContainer(
      overrides: [libraryServiceProvider.overrideWithValue(library)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Row(
            children: [
              for (final id in [1, 2])
                Consumer(
                  builder: (context, ref, _) => SongCover(
                    art: CoverArt(
                      seedKey: '$id',
                      title: 'Song',
                      artworkBytes: ref
                          .watch(artworkProvider((mediaStoreId: id, sizePx: 160)))
                          .value,
                    ),
                    size: 52,
                    radius: 8,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    library.arrive(1);
    await tester.pump();
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);

    container.read(artworkCacheProvider).clear();
    tester.binding.handleMemoryPressure();
    await tester.pump();
    expect(find.byType(Image), findsOneWidget, reason: 'the cover on screen stays');

    library.arrive(2);
    await tester.pump();
    await tester.pump();
    expect(find.byType(Image), findsNWidgets(2), reason: 'the one that was loading still comes');
    expect(library.loads, [1, 2], reason: 'nothing on screen loads again');
    expect(tester.takeException(), isNull);
  });
}
