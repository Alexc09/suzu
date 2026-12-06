import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/favourites_repository.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/now_playing/lyrics/lyrics_mode_layout.dart';
import 'package:music_player/features/now_playing/now_playing_add.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/data/settings/now_playing_style.dart';
import 'package:music_player/data/settings/now_playing_add_target_store.dart';
import 'package:music_player/features/now_playing/sleep_timer/sleep_timer.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'now_playing_test_kit.dart';

/// The ⋮ menu (Now playing style, Sleep timer, Song info, Edit tags), the four styles, the
/// sleep timer and the Add quick action.
void main() {
  late AppDatabase db;
  late List<int> ids;
  late FakePlayerService player;
  late InMemorySettingsStore settings;
  final clock = FixedClock(DateTime(2026, 3, 1, 15));
  final tagEditorCalls = <int>[];
  final addSheetCalls = <int>[];

  setUpAll(loadAppFonts);

  Future<void> start(WidgetTester tester, {Map<String, Object?> saved = const {}}) async {
    await tester.runAsync(() async {
      (db, ids) = await nowPlayingDatabase(analysed: const [0, 1, 2]);
    });
    player = idlePlayer();
    settings = InMemorySettingsStore(saved);
    tagEditorCalls.clear();
    addSheetCalls.clear();
    await player.setQueue([
      for (var i = 0; i < 3; i++) queueItem(ids[i], title: madeUpTitles[i]),
    ], playWhenReady: false);
  }

  Widget app({Brightness brightness = Brightness.light, double textScale = 1}) => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(clock.asClock),
      tuningProvider.overrideWithValue(const Tuning()),
      playerServiceProvider.overrideWithValue(player),
      libraryServiceProvider.overrideWithValue(FakeLibraryService()),
      nowPlayingHostProvider.overrideWithValue(RecordingNowPlayingHost()),
      sharedSettingsStoreProvider.overrideWithValue(settings),
      nowPlayingMenuSeamsProvider.overrideWithValue(
        NowPlayingMenuSeams(
          openTagEditor: (context, songId) => tagEditorCalls.add(songId),
          openAddToPlaylist: (context, songId) async => addSheetCalls.add(songId),
        ),
      ),
    ],
    child: themedApp(
      const NowPlayingPage(),
      brightness: brightness,
      textScale: textScale,
      disableAnimations: true,
    ),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
    player.dispose();
    await tester.pump(const Duration(seconds: 5));
  }

  Future<void> openMenuItem(WidgetTester tester, String item) async {
    await tester.tap(find.byTooltip('More options'));
    await settle(tester);
    await tester.tap(find.text(item).last);
    await settle(tester);
  }

  testWidgets('the ⋮ menu lists style, sleep timer, Song info and Edit tags', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.byTooltip('More options'));
    await settle(tester);
    for (final item in ['Now playing style', 'Sleep timer', 'Edit tags']) {
      expect(find.text(item), findsOneWidget);
    }
    // The menu's Song info, over the page's Song info button.
    expect(find.text('Song info'), findsNWidgets(2));
    await tester.tap(find.text('Edit tags'));
    await settle(tester);
    expect(tagEditorCalls, [ids[0]]);
    await finish(tester);
  });

  for (final variant in themeVariants) {
    testWidgets('every Now playing style and the style sheet in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await start(tester);
      await tester.pumpWidget(app(brightness: variant.brightness, textScale: variant.textScale));
      await settle(tester);
      await openMenuItem(tester, 'Now playing style');
      expect(find.text('Also in Settings › Look.'), findsOneWidget);
      for (final name in ['Big cover', 'Blurred cover', 'Minimal', 'Lyrics first']) {
        expect(find.text(name), findsOneWidget);
      }
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);

      for (final name in ['Blurred cover', 'Minimal', 'Lyrics first', 'Big cover']) {
        if (find.text(name).evaluate().isEmpty) await openMenuItem(tester, 'Now playing style');
        await tester.tap(find.text(name));
        await settle(tester);
        expect(find.text('Paper Lanterns'), findsWidgets, reason: name);
        expect(tester.takeException(), isNull, reason: name);
      }
      await finish(tester);
    });
  }

  testWidgets('Minimal hides the pills; Lyrics first opens on the lyrics; the pick is saved', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('Song info'), findsOneWidget);

    await openMenuItem(tester, 'Now playing style');
    await tester.tap(find.text('Minimal'));
    await settle(tester);
    expect(find.text('Song info'), findsNothing);
    expect(settings.saved[NowPlayingStyleStore.key], 'minimal');

    await openMenuItem(tester, 'Now playing style');
    await tester.tap(find.text('Lyrics first'));
    await settle(tester);
    expect(find.byType(LyricsModeLayout), findsOneWidget);
    expect(settings.saved[NowPlayingStyleStore.key], 'lyricsFirst');
    await finish(tester);
  });

  testWidgets('a saved Lyrics first style opens Now playing on the lyrics', (tester) async {
    usePhoneWindow(tester);
    await start(tester, saved: {NowPlayingStyleStore.key: 'lyricsFirst'});
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.byType(LyricsModeLayout), findsOneWidget);
    await finish(tester);
  });

  testWidgets('the sleep timer pauses after 30 minutes, says so, and can be cancelled', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester);
    await player.play();
    await tester.pumpWidget(app());
    await settle(tester);
    await openMenuItem(tester, 'Sleep timer');
    expect(find.text('Music fades out and stops.'), findsOneWidget);
    expect(find.text('1 hour'), findsOneWidget);
    expect(find.text('Turn off the timer'), findsNothing);
    await tester.tap(find.text('30 minutes'));
    await settle(tester);
    expect(find.text('Music stops in 30 minutes'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    await openMenuItem(tester, 'Sleep timer · on');
    expect(find.text('Turn off the timer'), findsOneWidget);
    await tester.tap(find.text('30 minutes'));
    await settle(tester);

    await tester.pump(const Duration(minutes: 29));
    expect(player.state.isPlaying, isTrue);
    await tester.pump(const Duration(minutes: 1, seconds: 1));
    await settle(tester);
    expect(player.state.isPlaying, isFalse);

    // Turn off from the sheet.
    await player.play();
    await openMenuItem(tester, 'Sleep timer');
    await tester.tap(find.text('45 minutes'));
    await settle(tester);
    await openMenuItem(tester, 'Sleep timer · on');
    await tester.tap(find.text('Turn off the timer'));
    await settle(tester);
    expect(find.text('Sleep timer off'), findsOneWidget);
    await tester.pump(const Duration(minutes: 46));
    expect(player.state.isPlaying, isTrue);
    await finish(tester);
  });

  testWidgets('"End of this song" pauses when the player moves to the next song', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await player.play();
    await tester.pumpWidget(app());
    await settle(tester);
    await openMenuItem(tester, 'Sleep timer');
    await tester.tap(find.text('End of this song'));
    await settle(tester);
    expect(find.text('Music stops after this song'), findsOneWidget);
    expect(player.state.isPlaying, isTrue);
    await player.skipToNext();
    await settle(tester);
    expect(player.state.isPlaying, isFalse);
    final container = ProviderScope.containerOf(tester.element(find.byType(NowPlayingPage)));
    expect(container.read(sleepTimerProvider), const SleepTimerOff());
    await finish(tester);
  });

  testWidgets('Add puts the song in Favourites; again says "Already in"; Change opens the sheet', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Add'));
    await settle(tester);
    expect(find.text('Added to Favourites'), findsOneWidget);
    final favourites = FavouritesRepository(db, clock.asClock);
    expect(await tester.runAsync(() => favourites.isFavourite(ids[0])), isTrue);
    expect(find.byTooltip('Remove from Favourites'), findsOneWidget);

    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).removeCurrentSnackBar();
    await tester.pump();
    await tester.tap(find.text('Add'));
    await settle(tester);
    expect(find.text('Already in Favourites'), findsOneWidget);
    await tester.tap(find.text('Change'));
    await settle(tester);
    expect(addSheetCalls, [ids[0]]);
    await finish(tester);
  });

  testWidgets('Add uses the saved playlist when it still exists', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    final playlistId = await tester.runAsync(
      () => PlaylistRepository(db, clock.asClock).create('Road Trip'),
    );
    settings.saved[NowPlayingAddTargetStore.key] = playlistId;
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Add'));
    await settle(tester);
    expect(find.text('Added to Road Trip'), findsOneWidget);
    await finish(tester);
  });
}
