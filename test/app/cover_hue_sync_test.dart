import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/theme_settings.dart';
import 'package:music_player/app/wiring/cover_hue_sync.dart';
import 'package:music_player/core/theme/oklch.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/fake_library_service.dart';

import '../features/player_bar/player_test_kit.dart';

/// The Tonal theme follows the playing song's cover.
void main() {
  late PlayerHarness h;
  final greenRgba = Uint8List.fromList([
    for (var i = 0; i < 20; i++) ...[...rgbaOf(oklch(0.6, 0.12, 150))],
  ]);

  Future<void> start({Map<int, Uint8List> artwork = const {}}) async {
    h = await PlayerHarness.start(
      songCount: 3,
      overrides: [
        artworkCacheProvider.overrideWithValue(
          ArtworkCache(
            FakeLibraryService(isPermissionGranted: true, artworkByMediaStoreId: artwork),
          ),
        ),
        // Real decoding needs the engine; here the "cover" bytes already are the pixels.
        coverPixelsProvider.overrideWithValue((cover) async => cover),
      ],
    );
    h.container.read(coverHueSyncProvider);
  }

  tearDown(() => h.dispose());

  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await pumpEventQueue();
    }
  }

  double tonalHue() => h.container.read(themeSettingsProvider).tonalHue;

  test('Tonal follows the hue of the playing song\'s cover', () async {
    await start(artwork: {1: greenRgba});
    await h.controller.playSongs(h.songIds, listName: 'Made-up list');
    await settle();
    expect(tonalHue(), closeTo(150, 1));
  });

  test('a song without a picture uses the hue of its default cover', () async {
    await start();
    await h.controller.playSongs(h.songIds, listName: 'Made-up list');
    await settle();
    expect(tonalHue(), defaultCoverHue('${h.songIds[0]}'));
  });

  test('the next song changes the hue', () async {
    await start(artwork: {1: greenRgba});
    await h.controller.playSongs(h.songIds, listName: 'Made-up list');
    await settle();
    await h.player.skipToNext();
    await settle();
    expect(tonalHue(), defaultCoverHue('${h.songIds[1]}'));
  });
}

/// The 4 RGBA bytes of [color].
List<int> rgbaOf(Color color) => [
  (color.r * 255).round(),
  (color.g * 255).round(),
  (color.b * 255).round(),
  255,
];
