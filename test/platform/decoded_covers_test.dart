import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/platform/artwork_cache.dart';

/// A 1x1 picture.
const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

void main() {
  testWidgets('decoded covers are dropped when their bytes are', (tester) async {
    final decoded = PaintingBinding.instance.imageCache;
    final limitBefore = decoded.maximumSize;
    addTearDown(() => decoded.maximumSize = limitBefore);
    limitDecodedCovers(decoded);

    const coverCount = ArtworkCache.defaultMaxEntries + 100;
    await tester.runAsync(() async {
      for (var song = 0; song < coverCount; song++) {
        // Each load gives a list of bytes of its own.
        final art = CoverArt(seedKey: '$song', title: 'Song', artworkBytes: base64Decode(_png));
        await tester.pumpWidget(
          MaterialApp(home: SongCover(art: art, size: 52, radius: 8)),
        );
        final image = tester.widget<Image>(find.byType(Image)).image;
        await precacheImage(image, tester.element(find.byType(Image)));
      }
    });

    expect(decoded.currentSize, ArtworkCache.defaultMaxEntries);
  });
}
