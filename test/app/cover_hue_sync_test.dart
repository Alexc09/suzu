import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/theme_settings.dart';
import 'package:music_player/app/wiring/cover_hue_sync.dart';
import 'package:music_player/core/theme/oklch.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';

import '../features/player_bar/player_test_kit.dart';

/// The theme's colours follow the playing song's cover.
void main() {
  late PlayerHarness h;

  /// The songs' covers by MediaStore id, as the files have them now.
  late Map<int, Uint8List> covers;
  final greenRgba = Uint8List.fromList([
    for (var i = 0; i < 20; i++) ...[...rgbaOf(oklch(0.6, 0.12, 150))],
  ]);

  final blueRgba = Uint8List.fromList([
    for (var i = 0; i < 20; i++) ...[...rgbaOf(oklch(0.6, 0.12, 250))],
  ]);

  Future<void> start({Map<int, Uint8List> artwork = const {}}) async {
    h = await PlayerHarness.start(
      songCount: 3,
      library: _CoverLibrary(covers = {...artwork}),
      overrides: [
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

  double? coverHue() => h.container.read(themeSettingsProvider).coverHue;

  test('the theme follows the hue of the playing song\'s cover', () async {
    await start(artwork: {1: greenRgba});
    await h.controller.playSongs(h.songIds, listName: 'Made-up list');
    await settle();
    expect(coverHue(), closeTo(150, 1));
  });

  test('a song without a picture uses the hue of its default cover', () async {
    await start();
    await h.controller.playSongs(h.songIds, listName: 'Made-up list');
    await settle();
    expect(coverHue(), defaultCoverHue('${h.songIds[0]}'));
  });

  test('a cover without colour gives no hue, so the theme keeps its own colours', () async {
    await start(
      artwork: {
        1: greenRgba,
        2: Uint8List.fromList([
          for (var i = 0; i < 20; i++) ...[120, 120, 120, 255],
        ]),
      },
    );
    await h.controller.playSongs(h.songIds, listName: 'Made-up list');
    await settle();
    expect(coverHue(), isNotNull);
    await h.player.skipToNext();
    await settle();
    expect(coverHue(), isNull);
  });

  test('the next song changes the hue', () async {
    await start(artwork: {1: greenRgba});
    await h.controller.playSongs(h.songIds, listName: 'Made-up list');
    await settle();
    await h.player.skipToNext();
    await settle();
    expect(coverHue(), defaultCoverHue('${h.songIds[1]}'));
  });

  test(
    'a changed cover of the playing song changes the hue at once, and so does its Undo',
    () async {
      await start(artwork: {1: greenRgba, 2: greenRgba});
      await h.controller.playSongs(h.songIds, listName: 'Made-up list');
      await settle();
      for (final (cover, hue) in [(blueRgba, 250.0), (greenRgba, 150.0)]) {
        covers[1] = cover;
        h.container.read(_coversChangedProvider)();
        await settle();
        expect(coverHue(), closeTo(hue, 1));
      }
      covers.remove(1);
      h.container.read(_coversChangedProvider)();
      await settle();
      expect(coverHue(), defaultCoverHue('${h.songIds[0]}'));
    },
  );

  test('a changed cover still counts after Android gave the song another id', () async {
    await start(artwork: {1: greenRgba});
    await h.controller.playSongs(h.songIds, listName: 'Made-up list');
    await settle();
    covers[91] = covers.remove(1)!;
    await h.container.read(libraryRepositoryProvider).updateSongRows({
      h.songIds[0]: const SongsCompanion(mediaStoreId: Value(91)),
    });
    await settle();
    expect(coverHue(), closeTo(150, 1));
    covers[91] = blueRgba;
    h.container.read(_coversChangedProvider)();
    await settle();
    expect(coverHue(), closeTo(250, 1));
  });

  testWidgets('an answer that never comes is waited for 10 s at most', (tester) async {
    h = (await tester.runAsync(
      () => PlayerHarness.start(
        songCount: 1,
        player: (timers) => _UnconnectedPlayer(periodicTimer: timers),
      ),
    ))!;
    bool isPending() => h.container.read(themeSettingsProvider).isCoverHuePending;
    h.container.read(coverHueSyncProvider);
    await tester.pump(const Duration(seconds: 9));
    expect(isPending(), isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(isPending(), isFalse);
  });

  test(
    'switched off, no song gives a colour; switched on, the song playing does at once',
    () async {
      await start(artwork: {1: greenRgba});
      final settings = h.container.read(appSettingsProvider.notifier);
      await h.controller.playSongs(h.songIds, listName: 'Made-up list');
      await settle();
      await settings.setColoursFollowSong(false);
      expect(coverHue(), isNull);
      await h.player.skipToNext();
      await settle();
      expect(coverHue(), isNull);
      await settings.setColoursFollowSong(true);
      expect(coverHue(), defaultCoverHue('${h.songIds[1]}'));
    },
  );
}

/// What the tag editor does once a new cover is saved.
final _coversChangedProvider = Provider<void Function()>(
  (ref) =>
      () => forgetCachedCovers(ref),
);

/// The app never reaches the playback service.
class _UnconnectedPlayer extends FakePlayerService {
  _UnconnectedPlayer({super.periodicTimer});

  @override
  Future<PlayerState> getState() => Completer<PlayerState>().future;
}

/// Covers that can change, like the ones in the song files.
class _CoverLibrary extends FakeLibraryService {
  _CoverLibrary(this._covers) : super(isPermissionGranted: true);

  final Map<int, Uint8List> _covers;

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) async => _covers[mediaStoreId];
}

/// The 4 RGBA bytes of [color].
List<int> rgbaOf(Color color) => [
  (color.r * 255).round(),
  (color.g * 255).round(),
  (color.b * 255).round(),
  255,
];
