import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/opened_files.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/ai_tag_chip.dart';
import 'package:music_player/core/widgets/sheet_message.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/settings/colours_follow_song.dart';
import 'package:music_player/core/song_file/song_file_menu.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/favourites_repository.dart';
import 'package:music_player/data/repositories/labels_repository.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/features/now_playing/now_playing_controls.dart';
import 'package:music_player/features/now_playing/now_playing_cover.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/song_info_seams.dart';
import 'package:music_player/features/now_playing/now_playing_background.dart';
import 'package:music_player/features/now_playing/now_playing_body.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/now_playing/now_playing_quick_actions.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/double_tap.dart';
import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../analysis_fakes.dart';
import '../delete_test_kit.dart';
import 'now_playing_test_kit.dart';

/// No randomness, so More like this always lists songs 2–6 (indexes 1–5) for song 1.
const _steadyTuning = Tuning(moreLikeThis: MoreLikeThisTuning(randomness: 0));

void main() {
  late AppDatabase db;
  late List<int> ids;
  late FakePlayerService player;
  late RecordingNowPlayingHost host;
  final clock = FixedClock(DateTime(2026, 3, 1, 15));

  setUpAll(loadAppFonts);

  /// Sets up the database and a player on song 1 of [madeUpTitles] (paused) unless [isEmpty].
  Future<void> start(WidgetTester tester, {bool isEmpty = false}) async {
    await tester.runAsync(() async {
      (db, ids) = await nowPlayingDatabase(analysed: const [0, 1, 2, 3, 4, 5]);
    });
    player = idlePlayer();
    host = RecordingNowPlayingHost();
    if (!isEmpty) {
      await player.setQueue([
        for (var i = 0; i < 3; i++) queueItem(ids[i], title: madeUpTitles[i]),
      ], playWhenReady: false);
    }
  }

  Widget app({
    Brightness brightness = Brightness.light,
    double textScale = 1,
    NowPlayingSession session = const NowPlayingSession(),
    bool isAiOn = true,
    Tuning tuning = _steadyTuning,
    List<Override> overrides = const [],
    Widget? home,
  }) => ProviderScope(
    overrides: [
      ...overrides,
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(clock.asClock),
      tuningProvider.overrideWithValue(tuning),
      playerServiceProvider.overrideWithValue(player),
      libraryServiceProvider.overrideWithValue(FakeLibraryService()),
      nowPlayingHostProvider.overrideWithValue(host),
      nowPlayingSessionProvider.overrideWithValue(session),
      aiEnabledProvider.overrideWithValue(isAiOn),
    ],
    child: themedApp(
      home ?? const NowPlayingPage(),
      brightness: brightness,
      textScale: textScale,
      disableAnimations: true,
    ),
  );

  /// Lets the database, background isolates and streams finish, then settles frames.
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
    await tester.pump(const Duration(seconds: 5)); // Lets snackbar timers end.
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pump();
    await tester.tap(find.text(text));
    await settle(tester);
  }

  for (final variant in themeVariants) {
    testWidgets('Now playing, Song info and More like this in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await start(tester);
      await tester.pumpWidget(
        app(
          brightness: variant.brightness,
          textScale: variant.textScale,
          session: const NowPlayingSession(listName: 'Road Trip'),
        ),
      );
      await settle(tester);
      expect(find.text('Paper Lanterns'), findsOneWidget);
      expect(find.text('Made-Up Artist 1'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);

      await tapText(tester, 'Song info');
      expect(find.text('Paper Lanterns · Made-Up Artist 1'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      Navigator.of(tester.element(find.text('Paper Lanterns · Made-Up Artist 1'))).pop();
      await settle(tester);

      await tapText(tester, 'More like this');
      expect(find.text('Play these next'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  }

  for (final doFollow in [true, false]) {
    testWidgets('the cover behind the page, colours follow the song: $doFollow', (tester) async {
      usePhoneWindow(tester);
      await start(tester);
      await tester.pumpWidget(
        app(overrides: [coloursFollowSongProvider.overrideWithValue(doFollow)]),
      );
      await settle(tester);
      final background = tester.widget<NowPlayingBackground>(find.byType(NowPlayingBackground));
      expect(background.art, doFollow ? isNotNull : isNull);
      await finish(tester);
    });
  }

  testWidgets('"Playing from" and a playlist\'s name are one button that opens it', (tester) async {
    usePhoneWindow(tester);
    final semantics = tester.ensureSemantics();
    await start(tester);
    await tester.pumpWidget(
      app(session: const NowPlayingSession(listName: 'Road Trip', canOpenList: true)),
    );
    await settle(tester);
    final button = find.bySemanticsLabel('Playing from\nRoad Trip');
    expect(tester.getSemantics(button), isSemantics(isButton: true, hasTapAction: true));
    expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    await expectAccessibleTapTargets(tester);
    await tester.tap(find.text('Playing from'));
    await tester.tap(find.text('Road Trip'));
    expect(host.openPlayingListCount, 2);

    // Any other list: plain text.
    await tester.pumpWidget(app(session: const NowPlayingSession(listName: 'Made-Up Album 1')));
    await settle(tester);
    await tester.tap(find.text('Made-Up Album 1'), warnIfMissed: false);
    expect(host.openPlayingListCount, 2);
    semantics.dispose();
    await finish(tester);
  });

  testWidgets('the head says which list is playing', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app(session: const NowPlayingSession(listName: 'Road Trip')));
    await settle(tester);
    expect(find.text('Playing from'), findsOneWidget);
    expect(find.text('Road Trip'), findsOneWidget);

    // No named list: the design's default, "Library".
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('Playing from'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('"Playing from" fits the head at 200% text', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(
      app(
        textScale: largeTextScale,
        session: const NowPlayingSession(listName: 'Road Trip'),
      ),
    );
    await settle(tester);
    expect(find.text('Road Trip'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  /// A Galaxy S23 (1080 × 2316 px at 2.625) with its status bar and 3-button navigation bar.
  void useGalaxyS23Window(WidgetTester tester) {
    usePhoneWindow(tester, size: const Size(1080, 2316) / 2.625, pixelRatio: 2.625);
    tester.view.padding = const FakeViewPadding(top: 110, bottom: 126);
    tester.view.viewPadding = const FakeViewPadding(top: 110, bottom: 126);
  }

  /// How far the cover mode's page can scroll.
  double scrollRange(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable).first).position.maxScrollExtent;

  // The quick actions were below the edge on the phone until the page was scrolled (2026-12-06).
  testWidgets('the whole page fits a Galaxy S23 without scrolling, with every line shown', (
    tester,
  ) async {
    useGalaxyS23Window(tester);
    await start(tester);
    await tester.pumpWidget(
      app(
        session: const NowPlayingSession(listName: 'Late night', shuffleKind: ShuffleKind.random),
      ),
    );
    await settle(tester);
    expect(find.text('Shuffle on'), findsOneWidget);
    expect(find.text('More like this'), findsOneWidget);
    final screenBottom = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final navigationBarTop = screenBottom - 126 / tester.view.devicePixelRatio;
    expect(tester.getBottomLeft(find.text('Lyrics')).dy, lessThanOrEqualTo(navigationBarTop));
    expect(scrollRange(tester), 0);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('at 200% text on a Galaxy S23 the page scrolls instead of overflowing', (
    tester,
  ) async {
    useGalaxyS23Window(tester);
    await start(tester);
    await tester.pumpWidget(
      app(
        textScale: largeTextScale,
        session: const NowPlayingSession(listName: 'Late night', shuffleKind: ShuffleKind.random),
      ),
    );
    await settle(tester);
    expect(scrollRange(tester), greaterThan(0));
    await tester.ensureVisible(find.text('Lyrics'));
    await tester.pump();
    expect(find.text('Lyrics').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  /// Every control of cover mode, by what the user sees or hears.
  List<Finder> everyControl() => [
    find.byTooltip('Close Now playing'),
    find.bySemanticsLabel(RegExp(r'^Shuffle(: |$)')),
    find.byTooltip('Previous'),
    find.bySemanticsLabel('Play'),
    find.byTooltip('Next'),
    find.byTooltip('Repeat off'),
    find.byType(Slider),
    find.text('More like this'),
    find.text('Song info'),
    find.text('Queue'),
    find.text('EQ & FX'),
    find.text('Chords'),
    find.text('Lyrics'),
  ];

  /// Checks that each of [everyControl] is fully inside the window minus the system bars.
  void expectEveryControlOnScreen(WidgetTester tester, EdgeInsets systemBars) {
    final window = Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
    final visible = systemBars.deflateRect(window);
    for (final control in everyControl()) {
      expect(control, findsOneWidget, reason: '$control');
      final rect = tester.getRect(control.first);
      expect(
        visible.contains(rect.topLeft) && visible.contains(rect.bottomRight - const Offset(1, 1)),
        isTrue,
        reason: '$control at $rect is outside $visible',
      );
    }
  }

  // Review R1-D02: in landscape every control was below the screen until the page was scrolled.
  for (final (name, bars) in [
    ('gesture navigation', const FakeViewPadding(top: 90, bottom: 63)),
    ('3-button navigation', const FakeViewPadding(top: 63, right: 126)),
  ]) {
    testWidgets('in landscape on a Galaxy S23 ($name) every control shows without scrolling', (
      tester,
    ) async {
      usePhoneWindow(tester, size: const Size(2340, 1080) / 2.625, pixelRatio: 2.625);
      tester.view.padding = bars;
      tester.view.viewPadding = bars;
      await start(tester);
      await tester.pumpWidget(
        app(
          session: const NowPlayingSession(listName: 'Late night', shuffleKind: ShuffleKind.random),
        ),
      );
      await settle(tester);
      expect(scrollRange(tester), 0);
      final systemBars = EdgeInsets.fromLTRB(bars.left, bars.top, bars.right, bars.bottom) / 2.625;
      expectEveryControlOnScreen(tester, systemBars);
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  }

  for (final isLyricsMode in [false, true]) {
    testWidgets('at 800 × 360 dp the player controls are all on the screen'
        '${isLyricsMode ? ', also with the lyrics' : ''}', (tester) async {
      const bars = FakeViewPadding(top: 24, bottom: 24);
      usePhoneWindow(tester, size: const Size(800, 360), pixelRatio: 1);
      tester.view.padding = bars;
      tester.view.viewPadding = bars;
      await start(tester);
      await tester.pumpWidget(
        app(
          session: const NowPlayingSession(listName: 'Late night', shuffleKind: ShuffleKind.random),
        ),
      );
      await settle(tester);
      if (isLyricsMode) {
        await tester.tap(find.text('Lyrics'));
        await settle(tester);
      }
      for (final control in [
        find.bySemanticsLabel(RegExp(r'^Shuffle(: |$)')),
        find.byTooltip('Previous'),
        find.bySemanticsLabel('Play'),
        find.byTooltip('Next'),
        find.byTooltip('Repeat off'),
      ]) {
        expect(tester.getRect(control.first).bottom, lessThanOrEqualTo(360 - 24));
      }
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  }

  testWidgets('at 200% text on a 360 dp phone no button word is cut or touches the next', (
    tester,
  ) async {
    usePhoneWindow(tester, size: const Size(360, 800));
    await start(tester);
    await tester.pumpWidget(app(textScale: largeTextScale));
    await settle(tester);
    for (final label in ['More like this', 'Song info', 'Chords']) {
      expectTextWhole(tester, find.text(label));
    }
    final words = [
      for (final label in ['Add', 'Queue', 'EQ & FX', 'Chords', 'Lyrics'])
        tester.getRect(find.text(label)),
    ];
    for (var i = 1; i < words.length; i++) {
      expect(words[i].left - words[i - 1].right, greaterThanOrEqualTo(4));
    }
    await finish(tester);
  });

  testWidgets('in landscape at 200% text the page scrolls instead of overflowing', (tester) async {
    usePhoneWindow(tester, size: const Size(2340, 1080) / 2.625, pixelRatio: 2.625);
    await start(tester);
    await tester.pumpWidget(
      app(
        textScale: largeTextScale,
        session: const NowPlayingSession(listName: 'Late night', shuffleKind: ShuffleKind.random),
      ),
    );
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(scrollRange(tester), greaterThan(0));
    await tester.ensureVisible(find.byTooltip('Next'));
    await tester.pump();
    expect(find.byTooltip('Next').hitTestable(), findsOneWidget);
    await finish(tester);
  });

  // Review R1-A06: the control row moved up when a 2-line title gave way to a 1-line one.
  for (final (name, setWindow) in [
    ('portrait', (WidgetTester tester) => useS23Window(tester)),
    (
      'landscape',
      (WidgetTester tester) =>
          usePhoneWindow(tester, size: const Size(2340, 1080) / 2.625, pixelRatio: 2.625),
    ),
  ]) {
    testWidgets('in $name the controls stay put when the title needs 2 lines or 1', (tester) async {
      setWindow(tester);
      await start(tester);
      const longTitle = 'A Made-Up Song Title So Long That It Has To Wrap Onto A Second Line';
      await tester.runAsync(
        () => db.customStatement('UPDATE songs SET title = ? WHERE id = ?', [longTitle, ids[1]]),
      );
      await tester.pumpWidget(app());
      await settle(tester);
      final shortTitleRow = tester.getRect(find.byTooltip('Next'));
      final shortTitleLines = tester.getSize(find.text(madeUpTitles[0])).height;

      await player.skipToNext();
      await settle(tester);
      expect(find.text(longTitle), findsOneWidget);
      expect(
        tester.getSize(find.text(longTitle)).height,
        greaterThan(shortTitleLines * 1.5),
        reason: 'the long title takes 2 lines',
      );
      expect(tester.getRect(find.byTooltip('Next')), shortTitleRow);
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  }

  // Review R1-A04: a 40.000 s song read 0:39 here (the player's length) and 0:40 in the Library.
  testWidgets('the end time is the length the Library shows', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.runAsync(
      () => db.customStatement('UPDATE songs SET duration_ms = 40000 WHERE id = ?', [ids[0]]),
    );
    await player.setQueue([
      queueItem(ids[0], title: madeUpTitles[0], durationMs: 39990),
    ], playWhenReady: false);
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('0:40'), findsOneWidget);
    expect(find.text('0:39'), findsNothing);
    await finish(tester);
  });

  // Bug hunt A finding 5: at the end of the queue a 12 s song read 0:11 of 0:12.
  testWidgets('a song at its end shows the same time on both sides', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.runAsync(
      () => db.customStatement('UPDATE songs SET duration_ms = 12000 WHERE id = ?', [ids[0]]),
    );
    await player.setQueue([
      queueItem(ids[0], title: madeUpTitles[0], durationMs: 11990),
    ], playWhenReady: false);
    await player.seekTo(11990);
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('0:12'), findsNWidgets(2));
    expect(find.text('0:11'), findsNothing);
    await finish(tester);
  });

  group('a song whose length Android does not know', () {
    Future<void> startWithoutLength(WidgetTester tester) async {
      usePhoneWindow(tester);
      await start(tester);
      await tester.runAsync(
        () => db.customStatement('UPDATE songs SET duration_ms = 0 WHERE id = ?', [ids[0]]),
      );
      await player.setQueue([
        queueItem(ids[0], title: madeUpTitles[0], durationMs: 0),
      ], playWhenReady: false);
      await player.seekTo(83000);
      await tester.pumpWidget(app());
      await settle(tester);
    }

    testWidgets('its time counts up; the bar stays at the start and can not be dragged', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await startWithoutLength(tester);
      expect(find.text('1:23'), findsOneWidget);
      final slider = tester.widget<Slider>(find.byType(Slider));
      expect(slider.value, slider.min);
      expect(slider.onChanged, isNull);
      expect(tester.getSemantics(find.byType(Slider)).getSemanticsData().value, '1:23');
      await player.seekTo(84000);
      await settle(tester);
      expect(find.text('1:24'), findsOneWidget);
      handle.dispose();
      await finish(tester);
    });

    testWidgets('the bar follows the song as soon as its length is saved', (tester) async {
      await startWithoutLength(tester);
      await tester.runAsync(() => db.songQueries.fillInLengths({ids[0]: 166000}));
      await settle(tester);
      expect(find.text('1:23'), findsOneWidget);
      expect(find.text('2:46'), findsOneWidget);
      final slider = tester.widget<Slider>(find.byType(Slider));
      expect(slider.value / slider.max, closeTo(0.5, 1e-9));
      expect(slider.onChanged, isNotNull);
      await finish(tester);
    });
  });

  testWidgets('an empty queue says nothing is playing', (tester) async {
    usePhoneWindow(tester);
    await start(tester, isEmpty: true);
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('Nothing is playing'), findsOneWidget);
    expect(find.text('Song info'), findsNothing);
    expect(find.byTooltip('Close Now playing'), findsOneWidget);
    await expectAccessibleTapTargets(tester);
    await finish(tester);
  });

  testWidgets('AI on shows the tag chip and More like this; AI off hides them', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('Sounds like: K-pop'), findsOneWidget);
    expect(find.text('More like this'), findsOneWidget);

    await tester.pumpWidget(app(isAiOn: false));
    await settle(tester);
    expect(find.text('Sounds like: K-pop'), findsNothing);
    expect(find.text('More like this'), findsNothing);
    expect(find.text('Song info'), findsOneWidget);

    await tapText(tester, 'Song info');
    expect(find.text('Paper Lanterns · Made-Up Artist 1'), findsOneWidget);
    expect(find.text('Style'), findsNothing);
    expect(find.text('Tags'), findsNothing);
    expect(find.text('File'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a long mix: the chip says Mix, Song info starts with "Long file" and shows '
      '"Mix" for tempo and key, in hours', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    // A made-up 1 h 12 min file with "Mix" in its title.
    await tester.runAsync(
      () => (db.update(db.songs)..where((s) => s.id.equals(ids[0]))).write(
        const SongsCompanion(title: Value('Rainy Cafe Jazz Mix'), durationMs: Value(4320000)),
      ),
    );
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('Mix · K-pop'), findsOneWidget);
    expect(find.text('Sounds like: K-pop'), findsNothing);
    expect(find.text('1:12:00'), findsWidgets);

    await tapText(tester, 'Song info');
    expect(find.text('Long file'), findsOneWidget);
    expect(find.text('Mix of many songs'), findsOneWidget);
    expect(find.text('Tempo and key change from song to song'), findsOneWidget);
    expect(find.text('Mix'), findsNWidgets(2));
    expect(find.text('Changes from song to song'), findsNWidgets(2));
    expect(find.text('A blend of the whole mix'), findsWidgets);
    expect(
      tester.getTopLeft(find.text('Long file')).dy,
      lessThan(tester.getTopLeft(find.text('Style')).dy),
      reason: '"Long file" is the first tag row',
    );
    await expectAccessibleTapTargets(tester);
    await finish(tester);
  });

  testWidgets('a song with no analysis has no chip and says "Not analysed yet"', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await player.setQueue([queueItem(ids[7], title: 'Iron Gate')], playWhenReady: false);
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('Iron Gate'), findsOneWidget);
    expect(find.text('More like this'), findsNothing);
    await tapText(tester, 'Song info');
    expect(find.text('Not analysed yet'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a song that could not be analysed says so, and moves nothing', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await player.setQueue([queueItem(ids[7], title: 'Iron Gate')], playWhenReady: false);
    final answer = Completer<void>();
    final sound = FakeSoundService()
      ..levelledSongs[ids[7]] = const LevelledSong(
        loudnessLufs: -14,
        origin: LoudnessOrigin.cantBeMeasured,
        isLevellingOn: true,
        targetLufs: -14,
        gainDb: 0,
        missingDb: 0,
        isFromNextStart: false,
        outputKind: SoundOutputKind.phoneSpeaker,
        outputName: '',
      )
      ..levelledSongDelay = answer.future;
    addTearDown(sound.dispose);
    await tester.pumpWidget(app(overrides: [soundServiceProvider.overrideWithValue(sound)]));
    await settle(tester);
    await tapText(tester, 'Song info');
    expect(find.text('Not analysed yet'), findsNothing, reason: 'not known yet');
    final fileRow = tester.getTopLeft(find.text('File'));
    answer.complete();
    await settle(tester);
    expect(find.text('Can’t be analysed'), findsOneWidget);
    expect(find.text('Not analysed yet'), findsNothing);
    expect(find.textContaining('The song may be silent, too short or damaged'), findsOneWidget);
    expect(tester.getTopLeft(find.text('File')), fileRow);
    await finish(tester);
  });

  const tagged = LevelledSong(
    loudnessLufs: -9.5,
    origin: LoudnessOrigin.tag,
    isLevellingOn: true,
    targetLufs: -14,
    gainDb: -4.5,
    missingDb: 0,
    isFromNextStart: false,
    outputKind: SoundOutputKind.phoneSpeaker,
    outputName: '',
  );
  for (final (name, loudness) in [
    ('with a ReplayGain tag', tagged),
    ('whose file can’t be read', null),
  ]) {
    for (final hasFailed in [true, false]) {
      testWidgets('a song $name, its analysis failed: $hasFailed', (tester) async {
        usePhoneWindow(tester);
        await start(tester);
        await player.setQueue([queueItem(ids[7], title: 'Iron Gate')], playWhenReady: false);
        final sound = FakeSoundService();
        if (loudness != null) sound.levelledSongs[ids[7]] = loudness;
        addTearDown(sound.dispose);
        final song = (await tester.runAsync(
          () => LibraryRepository(db, DateTime.now).songsByIds([ids[7]]),
        ))!.single;
        // Another song's failure says nothing about this one.
        final analysis = FakeAnalysis()
          ..failedSongs = {song.mediaStoreId + 1, if (hasFailed) song.mediaStoreId};
        await tester.pumpWidget(
          app(overrides: [soundServiceProvider.overrideWithValue(sound), ...analysis.overrides]),
        );
        await settle(tester);
        await tapText(tester, 'Song info');
        expect(find.text('Can’t be analysed'), hasFailed ? findsOneWidget : findsNothing);
        expect(find.text('Not analysed yet'), hasFailed ? findsNothing : findsOneWidget);
        await finish(tester);
      });
    }
  }

  testWidgets('a tap of the shuffle button goes on to the next kind; a '
      'long-press opens the Shuffle sheet', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Shuffle: Off'));
    await settle(tester);
    expect((host.tapShuffleCount, host.chooseShuffleCount), (1, 0));

    await tester.longPress(find.bySemanticsLabel('Shuffle: Off'));
    await settle(tester);
    expect((host.tapShuffleCount, host.chooseShuffleCount), (1, 1));
    await finish(tester);
  });

  testWidgets('a third line under Playing from says which shuffle is on', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app(session: const NowPlayingSession(listName: 'Late night')));
    await settle(tester);
    expect(find.text('Shuffle on'), findsNothing);

    await tester.pumpWidget(
      app(
        session: const NowPlayingSession(listName: 'Late night', shuffleKind: ShuffleKind.random),
      ),
    );
    await settle(tester);
    expect(find.text('Shuffle on'), findsOneWidget);
    expect(find.bySemanticsLabel('Shuffle'), findsOneWidget);

    await tester.pumpWidget(
      app(
        session: const NowPlayingSession(
          listName: 'Late night',
          shuffleKind: ShuffleKind.similarity,
        ),
      ),
    );
    await settle(tester);
    expect(find.text('Shuffle by similarity on'), findsOneWidget);
    expect(find.bySemanticsLabel('Shuffle: Shuffle by similarity'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('play/pause, next and repeat drive the player', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    final semantics = tester.ensureSemantics();

    await tester.tap(find.bySemanticsLabel('Play'));
    await settle(tester);
    expect(player.state.isPlaying, isTrue);
    expect(find.bySemanticsLabel('Pause'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Pause'));
    await settle(tester);
    expect(player.state.isPlaying, isFalse);

    await tester.tap(find.byTooltip('Next'));
    await settle(tester);
    expect(player.state.currentSongId, ids[1]);
    expect(find.text('Glass River'), findsOneWidget);

    await tester.tap(find.byTooltip('Repeat off'));
    await settle(tester);
    expect(find.byTooltip('Repeat all'), findsOneWidget);
    semantics.dispose();
    await finish(tester);
  });

  testWidgets('the EQ & FX quick action opens the sheet EQ & FX through the host', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);

    await tapText(tester, 'EQ & FX');
    expect(host.openEffectsCount, 1);
    expect(host.openQueueCount, 0);
    await finish(tester);
  });

  testWidgets('the heart adds to and removes from Favourites with a pop-up and no Undo', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.byTooltip('Add to Favourites'));
    await settle(tester);
    expect(find.text('Added to Favourites'), findsWidgets);
    expect(find.byTooltip('Remove from Favourites'), findsOneWidget);
    final favourites = FavouritesRepository(db, clock.asClock);
    expect(await tester.runAsync(() => favourites.isFavourite(ids[0])), isTrue);

    // The design's pop-up has no action.
    expect(find.text('Undo'), findsNothing);

    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger)).removeCurrentSnackBar();
    await tester.pump();
    await tester.tap(find.byTooltip('Remove from Favourites'));
    await settle(tester);
    expect(find.text('Removed from Favourites'), findsWidgets);
    expect(await tester.runAsync(() => favourites.isFavourite(ids[0])), isFalse);
    expect(find.byTooltip('Add to Favourites'), findsOneWidget);
    await finish(tester);
  });

  // Review R1-B09: taggers write "Unknown Artist" for a song with no artist.
  testWidgets('a song tagged "Unknown Artist" shows "Unknown artist"', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.runAsync(
      () => (db.update(db.songs)..where((s) => s.id.equals(ids[0]))).write(
        const SongsCompanion(artist: Value('Unknown Artist')),
      ),
    );
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('Unknown artist'), findsOneWidget);
    expect(find.text('Unknown Artist'), findsNothing);
    await finish(tester);
  });

  // The page was built 3 times in its first 3 frames, which made it open with late frames.
  testWidgets('while it opens, the page is built once and its parts once more for the tags', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(
      app(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(NowPlayingPage.route()),
            child: const Text('Open Now playing'),
          ),
        ),
      ),
    );
    var pageBuilds = 0;
    var bodyBuilds = 0;
    debugOnRebuildDirtyWidget = (element, _) {
      if (element.widget is NowPlayingPage) pageBuilds++;
      if (element.widget is NowPlayingBody) bodyBuilds++;
    };
    try {
      await tester.tap(find.text('Open Now playing'));
      await settle(tester);
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
    expect(find.byType(AiTagChip), findsOneWidget, reason: 'the tags have come in');
    final background = tester.widget<NowPlayingBackground>(find.byType(NowPlayingBackground));
    expect(background.art?.title, 'Paper Lanterns', reason: 'the background has the song');
    expect(pageBuilds, 1);
    expect(bodyBuilds, 2);
    await finish(tester);
  });

  // Review R2-E03: the snackbar after the heart or shuffle hid the Queue, Sound, Speed and Lyrics
  // buttons for 4 s. Now playing is opened as a page over another one, as in the app.
  const portrait = Size(1080, 2340);
  const portraitBars = FakeViewPadding(top: 110, bottom: 63);
  for (final (name, size, bars) in [
    ('portrait', portrait, portraitBars),
    // The S23's camera cutout (137 px) is on the left when turned one way, on the right the other.
    ('landscape', const Size(2340, 1080), const FakeViewPadding(left: 137, top: 63, bottom: 63)),
    (
      'landscape turned the other way',
      const Size(2340, 1080),
      const FakeViewPadding(right: 137, top: 63, bottom: 63),
    ),
    (
      'landscape without a cutout',
      const Size(2340, 1080),
      const FakeViewPadding(top: 63, bottom: 63),
    ),
  ]) {
    testWidgets('on a Galaxy S23 in $name the heart\'s snackbar covers no button', (tester) async {
      // Opened in portrait, then turned, as on the phone where a stale place showed up.
      usePhoneWindow(tester, size: portrait / 2.625, pixelRatio: 2.625);
      tester.view.padding = portraitBars;
      tester.view.viewPadding = portraitBars;
      await start(tester);
      await tester.pumpWidget(
        app(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(NowPlayingPage.route()),
              child: const Text('Open Now playing'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Now playing'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      tester.view.physicalSize = size;
      tester.view.padding = bars;
      tester.view.viewPadding = bars;
      await settle(tester);

      final screen = Offset.zero & size / 2.625;
      expect(
        tester.getRect(find.byType(NowPlayingBackground)),
        rectMoreOrLessEquals(screen, epsilon: 0.01),
        reason: 'its colours also fill the strips beside the camera and the navigation bar',
      );
      final clear = Rect.fromLTRB(
        bars.left / 2.625,
        bars.top / 2.625,
        screen.right - bars.right / 2.625,
        screen.bottom - bars.bottom / 2.625,
      ).inflate(0.01);
      final body = tester.getRect(find.byType(NowPlayingBody));
      expect(clear.contains(body.topLeft) && clear.contains(body.bottomRight), isTrue);

      await tester.tap(find.byTooltip('Add to Favourites'));
      await settle(tester);

      final snackBar = find.descendant(
        of: find.byType(NowPlayingPage),
        matching: find.byType(SnackBar),
      );
      expect(snackBar, findsOneWidget);
      final shown = tester.getRect(find.descendant(of: snackBar, matching: find.byType(GlassPane)));
      for (final control in [
        find.text('Queue'),
        find.text('Lyrics'),
        find.text('Song info'),
        find.byTooltip('Remove from Favourites'),
        find.byType(NowPlayingSeekBar),
        find.byType(NowPlayingControls),
      ]) {
        final at = tester.getRect(control);
        expect(shown.overlaps(at), isFalse, reason: '$control is under the snackbar');
      }
      final cover = tester.getRect(find.byType(NowPlayingBigCover));
      expect(
        shown.bottom,
        moreOrLessEquals(cover.bottom - 12, epsilon: 0.5),
        reason: '12 above the lower edge of the cover',
      );
      if (name.startsWith('landscape')) {
        expect((shown.left, shown.right), (cover.left, cover.right), reason: 'cover column');
      }
      expect(shown.top, greaterThan(bars.top / 2.625), reason: 'under the status bar');
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  }

  for (final view in [null, 'Lyrics']) {
    testWidgets('the length bar’s handle can be dragged from its outer edge (${view ?? 'cover'})', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await start(tester);
      await tester.pumpWidget(app());
      await settle(tester);
      if (view != null) {
        await tester.tap(find.text(view));
        await settle(tester);
      }
      final bar = tester.getRect(
        find.descendant(of: find.byType(NowPlayingSeekBar), matching: find.byType(GlassSlider)),
      );
      // The handle stands out over the page's padding, where its parents end.
      expect(bar.left, lessThan(tester.getRect(find.byType(NowPlayingSeekBar)).left));
      for (final (from, to) in [(bar.left + 1, 200.0), (200.0, bar.left + 1)]) {
        await tester.dragFrom(Offset(from, bar.center.dy), Offset(to - from, 0));
        await settle(tester);
        expect(player.state.positionMs, to == 200 ? greaterThan(0) : 0);
      }
      await finish(tester);
    });
  }

  testWidgets('the next song starts while the length bar is dragged: it does not jump', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    final bar = find.descendant(
      of: find.byType(NowPlayingSeekBar),
      matching: find.byType(GlassSlider),
    );
    double shown() => tester.widget<GlassSlider>(bar).value;

    final finger = await tester.startGesture(tester.getCenter(bar));
    await finger.moveBy(const Offset(30, 0));
    await finger.moveBy(const Offset(30, 0));
    await tester.pump();
    final before = player.state.currentSongId;
    expect(shown(), greaterThan(0));
    expect(shown(), isNot(player.state.positionMs));
    await player.skipToNext();
    await settle(tester);
    expect(player.state.currentSongId, isNot(before));
    expect(shown(), player.state.positionMs);
    await finger.moveBy(const Offset(10, 0));
    await finger.up();
    await settle(tester);
    expect(player.state.positionMs, 0);
    expect(shown(), 0);
    await finish(tester);
  });

  testWidgets('Song info shows the loudness and follows a change while it is open', (tester) async {
    const levelled = LevelledSong(
      loudnessLufs: -22.5,
      origin: LoudnessOrigin.measured,
      isLevellingOn: true,
      targetLufs: -14,
      gainDb: 8.5,
      missingDb: 0,
      isFromNextStart: false,
      outputKind: SoundOutputKind.phoneSpeaker,
      outputName: '',
    );
    usePhoneWindow(tester);
    await start(tester);
    await tester.runAsync(
      () => db.analysisQueries.updateAll({
        ids.first: const SongAnalysisCompanion(
          loudnessVersion: Value(1),
          loudnessLufs: Value(-22.5),
        ),
      }),
    );
    final answer = Completer<void>();
    final sound = FakeSoundService()
      ..levelledSongs[ids.first] = levelled
      ..levelledSongDelay = answer.future;
    addTearDown(sound.dispose);
    await tester.pumpWidget(app(overrides: [soundServiceProvider.overrideWithValue(sound)]));
    await settle(tester);
    await tapText(tester, 'Song info');
    // The card is there before the file's tag is read, and nothing moves after.
    expect(find.text('Loudness'), findsOneWidget);
    final fileRow = tester.getTopLeft(find.text('File'));
    answer.complete();
    await settle(tester);
    expect(find.text('−22.5 LUFS'), findsOneWidget);
    expect(find.textContaining('makes it 8.5 dB louder on Phone speaker'), findsOneWidget);
    expect(tester.getTopLeft(find.text('File')), fileRow);
    expect(
      tester.getTopLeft(find.text('Loudness')).dy,
      inExclusiveRange(tester.getTopLeft(find.text('Energy')).dy, fileRow.dy),
    );

    sound.setLevelledSong(ids.first, levelled.copyWith(targetLufs: -18, gainDb: 4.5));
    await settle(tester);
    expect(find.textContaining('4.5 dB louder'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('Song info › Delete from phone closes the sheet and deletes the song', (
    tester,
  ) async {
    final deletes = DeleteRecorder();
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app(overrides: [deletes.override]));
    await settle(tester);
    await tapText(tester, 'Song info');
    await tapText(tester, 'Delete from phone');
    expect(find.text('Paper Lanterns · Made-Up Artist 1'), findsNothing);
    expect(deletes.calls, [
      '${[ids[0]]} place:none',
    ]);
    await finish(tester);
  });

  testWidgets('Song info shows the tags, "Fixed by you" and the energy word', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.runAsync(
      () => LabelsRepository(db, clock.asClock, const LabelTuning()).addFix(
        UserLabelFix(
          songId: ids[0],
          field: LabelField.style,
          action: LabelFixAction.set,
          value: 'Rock---Punk',
        ),
      ),
    );
    final undone = <(int, LabelField)>[];
    await tester.pumpWidget(
      app(
        overrides: [
          songInfoSeamsProvider.overrideWithValue(
            SongInfoSeams(undoTagFix: (_, songId, field) => undone.add((songId, field))),
          ),
        ],
      ),
    );
    await settle(tester);
    await tapText(tester, 'Song info');

    expect(find.text('Sounds like: K-pop · Punk'), findsWidgets);
    expect(find.text('Fixed by you'), findsOneWidget);
    // The fixed row says what the AI said, and its Undo goes through the seam.
    expect(find.text('AI said: K-pop'), findsOneWidget);
    await tester.ensureVisible(find.text('Undo'));
    await tester.tap(find.text('Undo'));
    expect(undone, [(ids[0], LabelField.style)]);
    // Edit tags is only in the menus.
    expect(find.text('Edit tags'), findsNothing);
    expect(find.textContaining('Tap “Wrong?”'), findsNothing);
    expect(find.text('Vocals'), findsOneWidget);
    expect(find.text('Korean'), findsOneWidget);
    expect(find.text('Music/Test/song 1.mp3'), findsOneWidget);
    // seedAnalysis: (0.5 + 0.5 + 0.1)/3 − 0.5/3 = 0.2, between Calm and Energetic.
    final semantics = tester.ensureSemantics();
    final energy = tester.getSemantics(find.bySemanticsLabel('Energy'));
    expect(energy.value, 'Steady');
    semantics.dispose();

    // The fixed style row offers "Change"; the others "Wrong?", each through the host.
    expect(find.text('Change'), findsOneWidget);
    await tester.ensureVisible(find.text('Change'));
    await tester.tap(find.text('Change'));
    await tester.pump();
    // The fix view takes Song info's place in the same sheet, and goes back to it.
    expect(find.text('Wrong?'), findsNothing);
    await tester.tap(find.text(fakeFixViewBack));
    await tester.pump();
    await tester.ensureVisible(find.text('Wrong?').first);
    await tester.tap(find.text('Wrong?').first);
    expect(host.wrongTagCalls, [(ids[0], LabelField.style), (ids[0], LabelField.vocals)]);
    await finish(tester);
  });

  testWidgets('a double tap opens or closes the "Wrong tag?" view and presses nothing in it', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tapText(tester, 'Song info');
    final wrong = find.text('Wrong?').first;
    await tester.ensureVisible(wrong);
    await tester.pump();
    final wrongPlace = tester.getCenter(wrong);
    await tapAtTime(tester, wrongPlace, const Duration(seconds: 1));
    await tester.pump();
    // The stand-in's one button is not where the finger is; the real view has its choices there.
    final back = tester.getCenter(find.text(fakeFixViewBack));
    await tapAtTime(tester, back, const Duration(milliseconds: 1160));
    await tester.pump();
    expect(find.text(fakeFixViewBack), findsOneWidget);

    await tapAtTime(tester, back, const Duration(seconds: 2));
    await tester.pump();
    expect(find.text(fakeFixViewBack), findsNothing);
    await tapAtTime(tester, wrongPlace, const Duration(milliseconds: 2160));
    await tester.pump();
    expect(find.text(fakeFixViewBack), findsNothing);
    await finish(tester);
  });

  testWidgets('a fix message from inside Song info shows over the sheet, then on the page', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.runAsync(
      () => LabelsRepository(db, clock.asClock, const LabelTuning()).addFix(
        UserLabelFix(
          songId: ids[0],
          field: LabelField.style,
          action: LabelFixAction.set,
          value: 'Rock---Punk',
        ),
      ),
    );
    var undoCount = 0;
    await tester.pumpWidget(
      app(
        overrides: [
          // As the real flows do: the message goes to Song info's own context.
          songInfoSeamsProvider.overrideWithValue(
            SongInfoSeams(
              undoTagFix: (context, _, _) => showSnackBarOverSheet(
                context,
                message: 'Made-up fix saved',
                onUndo: () => undoCount++,
              ),
            ),
          ),
        ],
      ),
    );
    await settle(tester);
    await tapText(tester, 'Song info');
    await tester.ensureVisible(find.text('AI said: K-pop'));
    await tester.tap(find.widgetWithText(TextButton, 'Undo'));
    await settle(tester);

    // Not under the sheet: it can be seen and its Undo tapped while Song info stays open.
    expect(find.text('Made-up fix saved').hitTestable(), findsOneWidget);
    expect(find.text('Paper Lanterns · Made-Up Artist 1'), findsOneWidget);

    Navigator.of(tester.element(find.text('Paper Lanterns · Made-Up Artist 1'))).pop();
    await settle(tester);
    expect(find.text('Paper Lanterns · Made-Up Artist 1'), findsNothing);
    await tester.tap(find.text('Undo').hitTestable());
    expect(undoCount, 1);
    await finish(tester);
  });

  testWidgets('Song info of a long mix not analysed yet has the "Long file" row', (tester) async {
    usePhoneWindow(tester);
    await start(tester, isEmpty: true);
    final mixId = (await tester.runAsync(
      () => seedSongs(db, [
        scannedSong(90, title: 'Made-up Rain Cafe Mix', durationMs: 25 * 60 * 1000),
      ]),
    ))!.single;
    await player.setQueue([queueItem(mixId, title: 'Made-up Rain Cafe Mix')], playWhenReady: false);
    await tester.pumpWidget(app());
    await settle(tester);
    await tapText(tester, 'Song info');

    expect(find.text('Long file'), findsOneWidget);
    expect(find.text('Mix of many songs'), findsOneWidget);
    expect(find.text('Not analysed yet'), findsOneWidget);
    await tester.tap(find.text('Wrong?'));
    await tester.pump();
    expect(host.wrongTagCalls, [(mixId, LabelField.longFile)]);
    await finish(tester);
  });

  testWidgets('Song info shows a tempo, key and mood fix with what the AI said', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    final labels = LabelsRepository(db, clock.asClock, const LabelTuning());
    await tester.runAsync(() async {
      for (final (field, value) in [(LabelField.bpm, '80'), (LabelField.key, 'D minor')]) {
        await labels.addFix(
          UserLabelFix(songId: ids[0], field: field, action: LabelFixAction.set, value: value),
        );
      }
      for (final fix in familyFixesFor(ids[0], TagFamily.mood, ['sad', 'acoustic'])) {
        await labels.addTagFamilyFix(fix);
      }
    });
    await tester.pumpWidget(app());
    await settle(tester);
    await tapText(tester, 'Song info');

    expect(find.text('80 BPM (slow)'), findsOneWidget);
    expect(find.text('D minor'), findsOneWidget);
    expect(find.text('Sad\u00a0· Acoustic'), findsOneWidget);
    expect(find.text('Fixed by you'), findsNWidgets(3));
    expect(find.text('Change'), findsNWidgets(3));
    // No seam wired for the tempo and key rows, so only Mood has Undo (through the host), and
    // there is no "Edit tags".
    await tester.ensureVisible(find.text('Undo'));
    await tester.tap(find.text('Undo'));
    expect(host.undoFamilyCalls, [(ids[0], TagFamily.mood)]);
    expect(find.text('Edit tags'), findsNothing);
    await finish(tester);
  });

  testWidgets('Back from "Wrong?" returns to Song info where it was; Back again closes it', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tapText(tester, 'Song info');
    final wrongMood = find.bySemanticsLabel('Mood is wrong? Change it');
    await tester.ensureVisible(wrongMood);
    await tester.pump();
    final place = tester.getTopLeft(find.text('Mood'));
    await tester.tap(wrongMood);
    await tester.pump();
    expect(host.wrongFamilyCalls, [(ids[0], TagFamily.mood, null)]);
    expect(find.text('Mood'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text(fakeFixViewBack), findsNothing);
    expect(tester.getTopLeft(find.text('Mood')), place);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Mood'), findsNothing);
    await finish(tester);
  });

  testWidgets('what the screen reader says on Now playing and More like this', (tester) async {
    usePhoneWindow(tester);
    final handle = tester.ensureSemantics();
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    expect(
      tester.getSemantics(find.byType(Slider)),
      isSemantics(
        label: 'Position in song',
        value: '0:00 of 3:20',
        isSlider: true,
        hasIncreaseAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.byType(AiTagChip)),
      isSemantics(isButton: true, hasTapAction: true, onTapHint: 'open Song info'),
    );

    await tapText(tester, 'More like this');
    expect(find.bySemanticsLabel('Scrim'), findsNothing);
    expect(find.bySemanticsLabel('Close'), findsOneWidget);
    final row = tester.getSemantics(find.bySemanticsLabel(RegExp('^Play Glass River')).first);
    expect('Glass River'.allMatches(row.label), hasLength(1));
    handle.dispose();
    await finish(tester);
  });

  testWidgets('More like this words closeness with the tuned cut-offs', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    // Songs 2–6 are cos(10°)…cos(50°) ≈ 0.98, 0.94, 0.87, 0.77, 0.64 close to song 1. With these
    // cut-offs only song 2 is very close; the defaults (0.85 / 0.70) would make three very close.
    const tuning = Tuning(
      moreLikeThis: MoreLikeThisTuning(randomness: 0),
      songTags: SongTagTuning(matchVeryCloseFrom: 0.95, matchCloseFrom: 0.90),
    );
    await tester.pumpWidget(app(tuning: tuning));
    await settle(tester);
    await tapText(tester, 'More like this');
    expect(find.text('Songs in your library that sound close to Paper Lanterns.'), findsOneWidget);
    for (var i = 1; i <= 5; i++) {
      expect(find.text(madeUpTitles[i]), findsOneWidget);
    }
    expect(find.text('Very close match'), findsOneWidget);
    expect(find.text('Loosely similar'), findsNWidgets(3));
    await finish(tester);
  });

  testWidgets('More like this calls a 0.90–0.95 match "Close match"', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    const tuning = Tuning(
      moreLikeThis: MoreLikeThisTuning(randomness: 0),
      songTags: SongTagTuning(matchVeryCloseFrom: 0.95, matchCloseFrom: 0.90),
    );
    await tester.pumpWidget(app(tuning: tuning));
    await settle(tester);
    await tapText(tester, 'More like this');
    expect(find.text('Close match'), findsOneWidget);
    await finish(tester);
  });

  for (final (name, size, textScale) in const [
    ('portrait', phoneSize, 1.0),
    ('a small phone', Size(360, 640), 1.0),
    ('landscape', Size(800, 360), 1.0),
    ('portrait at 200% text', phoneSize, largeTextScale),
    ('a small phone at 200% text', Size(360, 640), largeTextScale),
    ('landscape at 200% text', Size(800, 360), largeTextScale),
  ]) {
    testWidgets('an opened file in $name: Queue and EQ & FX centred, 32 apart, with no empty band '
        'above', (tester) async {
      usePhoneWindow(tester, size: size);
      await start(tester);
      final file = songOfOpenedFile(const OpenedFile(songId: -1, title: 'Voice Note'));
      await player.setQueue([queueItem(-1, title: 'Voice Note')]);
      await tester.pumpWidget(
        app(
          textScale: textScale,
          overrides: [
            openedFileSongProvider.overrideWithValue((id) async => id == -1 ? file : null),
          ],
        ),
      );
      await settle(tester);
      await tester.ensureVisible(find.text('EQ & FX'));
      await tester.pump();
      Rect button(String label) =>
          tester.getRect(find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first);
      final row = tester.getRect(find.byType(NowPlayingQuickActions));
      final queue = button('Queue');
      final effects = button('EQ & FX');
      expect(effects.left - queue.right, moreOrLessEquals(32));
      expect((queue.left + effects.right) / 2, moreOrLessEquals(row.center.dx));
      for (final rect in [queue, effects]) {
        expect(rect.width, greaterThanOrEqualTo(60));
        expect(rect.height, greaterThanOrEqualTo(52));
      }
      // In landscape the row stands under the cover, beside the controls.
      final isLandscape = size.width > size.height;
      final above = isLandscape ? find.byType(NowPlayingBigCover) : find.byType(NowPlayingControls);
      expect(row.top - tester.getRect(above).bottom, inInclusiveRange(0, 12));
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  }

  testWidgets('a library song keeps its five buttons spread over the width', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    final row = tester.getRect(find.byType(NowPlayingQuickActions));
    Rect button(String label) =>
        tester.getRect(find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first);
    expect(button('Add').left, moreOrLessEquals(row.left + 4));
    expect(button('Lyrics').right, moreOrLessEquals(row.right - 4));
    await finish(tester);
  });

  testWidgets('a file opened from another app shows only what works without the library', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester);
    final file = songOfOpenedFile(const OpenedFile(songId: -1, title: 'Voice Note'));
    final overrides = [
      openedFileSongProvider.overrideWithValue((id) async => id == -1 ? file : null),
      songFileMenuProvider.overrideWithValue((_, _) {}),
    ];
    // Opened while the chords of a library song show: they go with that song.
    await tester.pumpWidget(
      app(overrides: overrides, home: const NowPlayingPage(startsInChords: true)),
    );
    await settle(tester);
    await player.setQueue([queueItem(-1, title: 'Voice Note')]);
    await settle(tester);

    expect(find.text('Voice Note'), findsWidgets);
    expect(find.text('Queue'), findsOneWidget);
    expect(find.text('EQ & FX'), findsOneWidget);
    for (final gone in ['Add', 'Chords', 'Lyrics', 'Song info', 'More like this']) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
    expect(find.byTooltip('Add to Favourites'), findsNothing);

    await tester.tap(find.byIcon(AppIcons.moreVert));
    await settle(tester);
    expect(find.text('Sleep timer'), findsOneWidget);
    for (final gone in ['Show lyrics', 'Song info', 'Save as a song file…', 'Delete from phone']) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
    await finish(tester);
  });

  testWidgets('Play these next queues every listed song through the host', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tapText(tester, 'More like this');
    await tapText(tester, 'Play these next');
    expect(host.playAllNextCalls, [
      [for (var i = 1; i <= 5; i++) ids[i]],
    ]);
    expect(find.text('Play these next'), findsNothing, reason: 'the sheet closes');
    expect(find.text('Up next: 5 songs that sound like this'), findsWidgets);
    await finish(tester);
  });

  testWidgets('tapping one song in More like this plays it next and skips to it', (tester) async {
    usePhoneWindow(tester);
    await start(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tapText(tester, 'More like this');
    await tapText(tester, 'Night Market');
    expect(host.playAllNextCalls, [
      [ids[3]],
    ]);
    expect(player.state.currentSongId, ids[1], reason: 'the fake host does not insert');
    await finish(tester);
  });
}
