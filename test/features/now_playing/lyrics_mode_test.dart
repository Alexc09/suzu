import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/lyrics/lyrics_http.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/lyrics/lyric_line_view.dart';
import 'package:music_player/features/now_playing/lyrics/lyrics_pane.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'lyrics_test_kit.dart';
import 'now_playing_test_kit.dart';

void main() {
  late AppDatabase db;
  late List<int> ids;
  late FakePlayerService player;
  late LyricsFakes fakes;
  final clock = FixedClock(DateTime(2026, 12, 6, 15));

  setUpAll(loadAppFonts);

  /// A player on song 1 of [madeUpTitles] at [positionMs]; [lrc] is its `.lrc` file.
  Future<void> start(
    WidgetTester tester, {
    String? lrc,
    int positionMs = 0,
    bool isPlaying = false,
    bool isOnlineOn = false,
  }) async {
    await tester.runAsync(() async {
      (db, ids) = await nowPlayingDatabase(analysed: const []);
    });
    fakes = LyricsFakes(isOnlineOn: isOnlineOn);
    if (lrc != null) fakes.lrcFile(1, lrc);
    player = idlePlayer();
    await player.setQueue([
      queueItem(ids[0], title: madeUpTitles[0]),
    ], playWhenReady: isPlaying);
    await player.seekTo(positionMs);
  }

  Widget app({
    Brightness brightness = Brightness.light,
    AppThemeChoice theme = AppThemeChoice.system,
    double textScale = 1,
    bool startsInLyrics = true,
    bool disableAnimations = true,
    Widget? home,
  }) => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(clock.asClock),
      tuningProvider.overrideWithValue(const Tuning()),
      playerServiceProvider.overrideWithValue(player),
      libraryServiceProvider.overrideWithValue(FakeLibraryService()),
      nowPlayingHostProvider.overrideWithValue(RecordingNowPlayingHost()),
      aiEnabledProvider.overrideWithValue(true),
      ...fakes.overrides,
    ],
    child: themedApp(
      home ?? NowPlayingPage(startsInLyrics: startsInLyrics),
      brightness: brightness,
      theme: theme,
      textScale: textScale,
      disableAnimations: disableAnimations,
    ),
  );

  /// Lets the database, files and streams finish. Never waits for the lyrics ticker to stop.
  Future<void> settle(WidgetTester tester, {int rounds = 6}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
    player.dispose();
    fakes.dispose();
    await tester.pump(const Duration(seconds: 5)); // Lets snackbar timers end.
  }

  LyricLineView lineView(WidgetTester tester, String text) => tester
      .widgetList<LyricLineView>(find.byType(LyricLineView))
      .singleWhere((view) => view.line.text == text);

  double fillOf(WidgetTester tester, String word) => tester
      .widget<LyricWordFill>(
        find.ancestor(
          of: find.text(word),
          matching: find.byType(LyricWordFill),
        ),
      )
      .fill;

  for (final variant in themeVariants) {
    testWidgets('synced lyrics with karaoke and translation in ${variant.name}', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await start(tester, lrc: madeUpLrc, positionMs: 6500);
      await tester.pumpWidget(
        app(brightness: variant.brightness, textScale: variant.textScale),
      );
      await settle(tester);
      expect(find.text('Karaoke'), findsOneWidget);
      expect(find.text('Translation'), findsOneWidget);
      expect(find.text('Translated line one'), findsOneWidget);
      expect(
        lineView(tester, 'Second made-up line').place,
        LyricLinePlace.current,
      );
      expect(lineView(tester, 'First made-up line').place, LyricLinePlace.past);
      await expectAccessibleTapTargets(tester);
      final file =
          'goldens/lyrics_synced_${variant.name.replaceAll(RegExp('[ %]+'), '_')}.png';
      await expectLater(find.byType(NowPlayingPage), matchesGoldenFile(file));
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  }

  // Fox is always light, so it has a light and a 200% text picture, no dark one.
  for (final variant in themeVariants.where(
    (variant) => variant.brightness == Brightness.light,
  )) {
    testWidgets('Fox: the player in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await start(tester, positionMs: 64000);
      await tester.pumpWidget(
        app(
          theme: AppThemeChoice.fox,
          textScale: variant.textScale,
          startsInLyrics: false,
        ),
      );
      await settle(tester);
      expect(find.text(madeUpTitles[0]), findsWidgets);
      final file =
          'goldens/player_fox_${variant.name.replaceAll(RegExp('[ %]+'), '_')}.png';
      await expectLater(find.byType(NowPlayingPage), matchesGoldenFile(file));
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  }

  testWidgets('lines, words and translations have their share of the text colour', (tester) async {
    usePhoneWindow(tester);
    await start(tester, lrc: madeUpLrc, positionMs: 6500);
    await tester.pumpWidget(app());
    await settle(tester);
    final colors = Theme.of(tester.element(find.byType(LyricLineView).first)).colorScheme;
    Color? colorOf(String text) =>
        DefaultTextStyle.of(tester.element(find.text(text))).style.color;
    expect(colorOf('First made-up line'), colors.onSurface.withValues(alpha: 0.42));
    expect(colorOf('Third line after a gap'), colors.onSurface.withValues(alpha: 0.50));
    expect(colorOf('Translated line one'), colors.onSurface.withValues(alpha: 0.72));
    final word = tester.widget<LyricWordFill>(find.byType(LyricWordFill).first);
    expect(word.sungColor, colors.onSurface);
    expect(word.unsungColor, colors.onSurface.withValues(alpha: 0.50));
    await finish(tester);
  });

  // Review R3-A02: landscape lyrics became one column and pushed every control below the screen.
  for (final (name, lrc) in [('with lyrics', madeUpLrc), ('without lyrics', null)]) {
    testWidgets('landscape on a Galaxy S23 ($name): two columns, every control on screen', (
      tester,
    ) async {
      const bars = FakeViewPadding(left: 137, top: 90, bottom: 63);
      usePhoneWindow(tester, size: const Size(2340, 1080) / 2.625, pixelRatio: 2.625);
      tester.view.padding = bars;
      tester.view.viewPadding = bars;
      await start(tester, lrc: lrc, positionMs: 6500);
      await tester.pumpWidget(app());
      await settle(tester);

      final window = Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
      final visible = (const EdgeInsets.fromLTRB(137, 90, 0, 63) / 2.625).deflateRect(window);
      for (final control in [
        find.byTooltip('Previous'),
        find.bySemanticsLabel('Play'),
        find.byTooltip('Next'),
        find.byType(Slider),
        find.text('Queue'),
        find.text('Lyrics'),
      ]) {
        expect(control, findsOneWidget, reason: '$control');
        final rect = tester.getRect(control);
        expect(
          visible.contains(rect.topLeft) && visible.contains(rect.bottomRight - const Offset(1, 1)),
          isTrue,
          reason: '$control at $rect is outside $visible',
        );
      }
      // The lyrics sit left of the controls, where the cover is in cover mode.
      final lyrics = tester.getRect(find.byType(LyricsPane));
      expect(lyrics.right, lessThan(tester.getRect(find.byTooltip('Next')).left));
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  }

  testWidgets('the current word fills as it is sung, between player updates', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester, lrc: madeUpLrc, positionMs: 6000, isPlaying: true);
    await tester.pumpWidget(app());
    await settle(tester);
    // The idle fake player sends no updates while the song plays: the view moves on alone.
    final startFill = fillOf(tester, 'made-up ');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(fillOf(tester, 'made-up '), greaterThan(startFill + 0.3));
    // Never more than 750 ms past the last update.
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 16));
    expect(fillOf(tester, 'line'), 0);
    expect(fillOf(tester, 'Second '), 1);
    await finish(tester);
  });

  testWidgets('Karaoke off lights the whole line; Translation off hides it', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester, lrc: madeUpLrc, positionMs: 6500);
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.byType(LyricWordFill), findsNWidgets(3));
    await tester.tap(find.text('Karaoke'));
    await settle(tester);
    expect(find.byType(LyricWordFill), findsNothing);
    expect(find.text('Second made-up line'), findsOneWidget);
    await tester.tap(find.text('Translation'));
    await settle(tester);
    expect(find.text('Translated line one'), findsNothing);
    expect(fakes.settings.saved['lyrics.karaokeWordByWord'], isFalse);
    expect(fakes.settings.saved['lyrics.showTranslation'], isFalse);
    await finish(tester);
  });

  testWidgets('tapping a line seeks just before it and makes it current', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester, lrc: madeUpLrc, positionMs: 1500);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.text('Third line after a gap'));
    await settle(tester);
    expect(player.state.positionMs, 19950);
    expect(
      lineView(tester, 'Third line after a gap').place,
      LyricLinePlace.current,
    );
    await finish(tester);
  });

  testWidgets(
    'an instrumental gap shows as three dots and seeks to its start',
    (tester) async {
      usePhoneWindow(tester);
      await start(tester, lrc: madeUpLrc, positionMs: 12000);
      await tester.pumpWidget(app());
      await settle(tester);
      final gap = tester
          .widgetList<LyricLineView>(find.byType(LyricLineView))
          .singleWhere((view) => view.line.isGap);
      expect(gap.place, LyricLinePlace.current);
      expect(find.bySemanticsLabel('Instrumental, 0:08'), findsOneWidget);
      await finish(tester);
    },
  );

  testWidgets('plain lyrics are a still list without chips', (tester) async {
    usePhoneWindow(tester);
    await start(tester, lrc: madeUpPlain);
    await tester.pumpWidget(app());
    await settle(tester);
    expect(find.text('Second made-up line'), findsOneWidget);
    expect(find.byType(LyricLineView), findsNothing);
    expect(find.text('Karaoke'), findsNothing);
    expect(find.text('Translation'), findsNothing);
    await finish(tester);
  });

  testWidgets('the Lyrics quick action turns lyrics mode on and off', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await start(tester, lrc: madeUpLrc, positionMs: 6500);
    await tester.pumpWidget(app(startsInLyrics: false));
    await settle(tester);
    expect(find.byType(LyricLineView), findsNothing);
    expect(find.text('Song info'), findsOneWidget);
    await tester.tap(find.text('Lyrics'));
    await settle(tester);
    expect(find.byType(LyricLineView), findsWidgets);
    expect(find.text('Song info'), findsNothing);
    await tester.tap(find.text('Lyrics').last);
    await settle(tester);
    expect(find.byType(LyricLineView), findsNothing);
    await finish(tester);
  });

  // Review R2-E02: Back in lyrics mode closed Now playing instead of going back to the cover.
  testWidgets(
    'Back in lyrics mode goes back to the cover; Back again closes Now playing',
    (tester) async {
      usePhoneWindow(tester);
      await start(tester, lrc: madeUpLrc, positionMs: 6500);
      await tester.pumpWidget(
        app(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  Navigator.of(context).push(NowPlayingPage.route()),
              child: const Text('Open Now playing'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Now playing'));
      await settle(tester);
      await tester.tap(find.text('Lyrics'));
      await settle(tester);
      expect(find.byType(LyricLineView), findsWidgets);

      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(NowPlayingPage), findsOneWidget);
      expect(find.byType(LyricLineView), findsNothing);
      expect(find.text('Song info'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await settle(tester);
      await tester.pump(const Duration(seconds: 1)); // The page slides away.
      expect(find.byType(NowPlayingPage), findsNothing);
      await finish(tester);
    },
  );

  group('no lyrics', () {
    for (final variant in themeVariants) {
      testWidgets('online lyrics off in ${variant.name}', (tester) async {
        usePhoneWindow(tester);
        await start(tester);
        await tester.pumpWidget(
          app(brightness: variant.brightness, textScale: variant.textScale),
        );
        await settle(tester);
        expect(find.text('No lyrics for this song'), findsOneWidget);
        expect(find.text('Turn on online lyrics'), findsOneWidget);
        expect(find.text('Karaoke'), findsNothing);
        await expectAccessibleTapTargets(tester);
        final file =
            'goldens/lyrics_none_${variant.name.replaceAll(RegExp('[ %]+'), '_')}.png';
        await expectLater(find.byType(NowPlayingPage), matchesGoldenFile(file));
        await finish(tester);
      });
    }

    testWidgets('"Turn on online lyrics" turns the setting on, with Undo', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await start(tester);
      await tester.pumpWidget(app());
      await settle(tester);
      await tester.tap(find.text('Turn on online lyrics'));
      await settle(tester);
      expect(
        find.text('Online lyrics on. Only lyrics lookups use the internet.'),
        findsOneWidget,
      );
      expect(find.text('Find lyrics online'), findsOneWidget);
      expect(
        find.text('Searches LRCLIB by title, artist, album and length.'),
        findsOneWidget,
      );
      expect(fakes.http.requests, isEmpty);
      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(find.text('Turn on online lyrics'), findsOneWidget);
      expect(fakes.settings.saved['lyrics.onlineLookup'], isFalse);
      await finish(tester);
    });

    testWidgets('found online: synced lyrics with "Lyrics from LRCLIB"', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await start(tester, isOnlineOn: true, positionMs: 1500);
      fakes.http.answer(200, lrclibAnswer(synced: madeUpLrc));
      await tester.pumpWidget(app());
      await settle(tester);
      await tester.tap(find.text('Find lyrics online'));
      await settle(tester, rounds: 40);
      expect(find.text('Lyrics from LRCLIB'), findsOneWidget);
      expect(find.text('First made-up line'), findsOneWidget);
      expect(fakes.http.requests, hasLength(1));
      await finish(tester);
    });

    testWidgets('found online without timing: "· without timing"', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await start(tester, isOnlineOn: true);
      fakes.http.answer(200, lrclibAnswer(plain: madeUpPlain));
      await tester.pumpWidget(app());
      await settle(tester);
      await tester.tap(find.text('Find lyrics online'));
      await settle(tester, rounds: 40);
      expect(find.text('Lyrics from LRCLIB · without timing'), findsOneWidget);
      await finish(tester);
    });

    testWidgets(
      'not found, no internet and unreachable each show their words',
      (tester) async {
        usePhoneWindow(tester);
        await start(tester, isOnlineOn: true);
        fakes.http.answer(404, '{"name":"TrackNotFound"}');
        fakes.http.answer(200, '[]');
        fakes.http.answer(200, '[]');
        fakes.http.answer(200, '[]');
        await tester.pumpWidget(app());
        await settle(tester);
        await tester.tap(find.text('Find lyrics online'));
        await settle(tester, rounds: 40);
        expect(find.text('LRCLIB has no lyrics for this song'), findsOneWidget);

        fakes.http.fail(LyricsHttpFailure.noInternet);
        await tester.tap(find.text('Search again'));
        await settle(tester, rounds: 40);
        expect(
          find.text('No internet connection. Lyrics lookups need it'),
          findsOneWidget,
        );

        fakes.http.fail(LyricsHttpFailure.unreachable);
        await tester.tap(find.text('Try again'));
        await settle(tester, rounds: 40);
        expect(
          find.text('Couldn’t reach LRCLIB. Try again later'),
          findsOneWidget,
        );
        expect(find.text('Try again'), findsOneWidget);
        await finish(tester);
      },
    );
  });
}
