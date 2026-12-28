import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/song_file/song_file_menu.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/now_playing/now_playing_menu_seams.dart';
import 'package:music_player/features/now_playing/now_playing_head.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/now_playing_mode.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/now_playing/sleep_timer/sleep_timer.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart' show SleepTimerOff;
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../delete_test_kit.dart';
import 'now_playing_test_kit.dart';

/// The ⋮ menu items, the sleep timer and the Add quick action.
void main() {
  late AppDatabase db;
  late List<int> ids;
  late FakePlayerService player;
  late InMemorySettingsStore settings;
  final clock = FixedClock(DateTime(2026, 3, 1, 15));
  final tagEditorCalls = <int>[];
  final trimCalls = <int>[];
  var deskCalls = 0;
  final songFileCalls = <int>[];
  final addSheetCalls = <int>[];
  late DeleteRecorder deletes;

  setUpAll(loadAppFonts);

  Future<void> start(WidgetTester tester, {Map<String, Object?> saved = const {}}) async {
    await tester.runAsync(() async {
      (db, ids) = await nowPlayingDatabase(analysed: const [0, 1, 2]);
    });
    player = idlePlayer();
    settings = InMemorySettingsStore(saved);
    tagEditorCalls.clear();
    trimCalls.clear();
    deskCalls = 0;
    songFileCalls.clear();
    addSheetCalls.clear();
    deletes = DeleteRecorder();
    await player.setQueue([
      for (var i = 0; i < 3; i++) queueItem(ids[i], title: madeUpTitles[i]),
    ], playWhenReady: false);
  }

  Widget app({
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool hasSongFiles = false,
    bool hasDesk = true,
    Widget page = const NowPlayingPage(),
  }) => ProviderScope(
    overrides: [
      if (hasSongFiles)
        songFileMenuProvider.overrideWithValue((_, songId) => songFileCalls.add(songId)),
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(clock.asClock),
      tuningProvider.overrideWithValue(const Tuning()),
      playerServiceProvider.overrideWithValue(player),
      libraryServiceProvider.overrideWithValue(FakeLibraryService()),
      nowPlayingHostProvider.overrideWithValue(RecordingNowPlayingHost()),
      sharedSettingsStoreProvider.overrideWithValue(settings),
      deletes.override,
      nowPlayingMenuSeamsProvider.overrideWithValue(
        NowPlayingMenuSeams(
          openTagEditor: (context, songId) => tagEditorCalls.add(songId),
          openTrimSong: (context, songId) => trimCalls.add(songId),
          openDesk: hasDesk ? (context) => deskCalls++ : null,
          openAddToPlaylist: (context, songId) async => addSheetCalls.add(songId),
        ),
      ),
    ],
    child: themedApp(page, brightness: brightness, textScale: textScale, disableAnimations: true),
  );

  /// Until a closing sheet is gone (about 300 ms): before that, no tap reaches the page.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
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

  testWidgets(
    'the ⋮ menu has Show lyrics, Speed and pitch, Sleep timer, Suzu on your desk, Song info, '
    'Edit tags, Trim song, Delete from phone',
    (tester) async {
      usePhoneWindow(tester);
      await start(tester);
      await tester.pumpWidget(app());
      await settle(tester);
      await tester.tap(find.byTooltip('More options'));
      await settle(tester);
      expect(openMenuLabels(), [
        'Show lyrics',
        'Speed and pitch',
        'Sleep timer',
        'Suzu on your desk',
        'Song info',
        'Edit tags',
        'Trim song',
        'Delete from phone',
      ]);
      await tester.tap(find.text('Edit tags'));
      await settle(tester);
      expect(tagEditorCalls, [ids[0]]);
      await openMenuItem(tester, 'Trim song');
      expect(trimCalls, [ids[0]]);
      // The same delete as every song's ⋮, for the song playing, from no list.
      await openMenuItem(tester, 'Delete from phone');
      expect(deletes.calls, [
        DeleteRecorder.describe([ids[0]], null),
      ]);
      expect(find.byType(NowPlayingPage), findsOneWidget, reason: 'the player stays open');
      await finish(tester);
    },
  );

  testWidgets('Suzu on your desk opens the page, also for a file opened from another app', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await openMenuItem(tester, 'Suzu on your desk');
    expect(deskCalls, 1);

    final openedFile = Center(
      child: NowPlayingMenuButton(songId: -3, mode: NowPlayingMode.cover, onToggle: (_) {}),
    );
    await tester.pumpWidget(app(page: openedFile));
    await settle(tester);
    await openMenuItem(tester, 'Suzu on your desk');
    expect(deskCalls, 2);
    await finish(tester);
  });

  testWidgets('without the desk page the menu leaves it out', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app(hasDesk: false));
    await settle(tester);
    await tester.tap(find.byTooltip('More options'));
    await settle(tester);
    expect(openMenuLabels(), isNot(contains('Suzu on your desk')));
    await finish(tester);
  });

  testWidgets('Save as a song file… comes after Trim song, for the song playing', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app(hasSongFiles: true));
    await settle(tester);
    await tester.tap(find.byTooltip('More options'));
    await settle(tester);
    final labels = openMenuLabels();
    expect(labels.sublist(labels.indexOf('Trim song')), [
      'Trim song',
      'Save as a song file…',
      'Delete from phone',
    ]);
    await tester.tap(find.text('Save as a song file…'));
    await settle(tester);
    expect(songFileCalls, [ids[0]]);
    await finish(tester);
  });

  testWidgets('Show lyrics does what the Lyrics button does; then it is Show cover', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await openMenuItem(tester, 'Show lyrics');
    expect(find.text('No lyrics for this song'), findsOneWidget);
    await openMenuItem(tester, 'Show cover');
    expect(find.text('No lyrics for this song'), findsNothing);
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
    expect(find.text('Music fades out and stops.'), findsNothing);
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

  testWidgets('the app opened again shows the timer that still runs, with the time left', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester);
    // Picked 8 minutes ago, before the app was closed; the playback service kept it.
    player = idlePlayer(now: () => DateTime.now().subtract(const Duration(minutes: 8)));
    await player.setQueue([queueItem(ids[0], title: madeUpTitles[0])]);
    await player.startSleepTimer(30);
    await tester.pumpWidget(app());
    await settle(tester);
    await openMenuItem(tester, 'Sleep timer · on');
    expect(find.text('Music stops in 22 minutes'), findsOneWidget);
    await tester.tap(find.text('Turn off the timer'));
    await settle(tester);
    expect(player.sleepTimer, const SleepTimerOff());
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

    // Opened again, the sheet says when the music stops: it does not fade out here.
    await openMenuItem(tester, 'Sleep timer · on');
    final sheet = find.byType(BottomSheetFrame);
    expect(
      find.descendant(of: sheet, matching: find.text('Music stops after this song')),
      findsOneWidget,
    );
    expect(find.text('Music fades out and stops.'), findsNothing);
    await tester.tap(find.descendant(of: sheet, matching: find.text('End of this song')));
    await settle(tester);

    await player.skipToNext();
    await settle(tester);
    expect(player.state.isPlaying, isFalse);
    final container = ProviderScope.containerOf(tester.element(find.byType(NowPlayingPage)));
    expect(container.read(sleepTimerProvider), const SleepTimerOff());
    await finish(tester);
  });

  testWidgets('Add opens the sheet at once and adds nothing by itself', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Add'));
    await settle(tester);
    expect(addSheetCalls, [ids[0]]);
    expect(find.byTooltip('Add to Favourites'), findsOneWidget);
    await finish(tester);
  });
}
