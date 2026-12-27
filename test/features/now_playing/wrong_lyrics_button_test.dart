import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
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

  setUpAll(loadAppFonts);

  /// Lets the database, files and streams finish.
  Future<void> settle(WidgetTester tester, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Reading the lyrics again takes several file reads, one or more rounds each.
  /// Waits for real work (files, database), which takes longer on a busy computer.
  Future<void> settleUntil(WidgetTester tester, bool Function() isDone) async {
    for (var i = 0; i < 100 && !isDone(); i++) {
      await settle(tester, rounds: 3);
    }
    await settle(tester, rounds: 3);
  }

  bool isShown(String text) => find.text(text).evaluate().isNotEmpty;

  Future<void> open(
    WidgetTester tester, {
    String? lrc,
    String? found,
    Size size = phoneSize,
    double textScale = 1,
    Locale locale = const Locale('en'),
  }) async {
    usePhoneWindow(tester, size: size);
    await tester.runAsync(() async => (db, ids) = await nowPlayingDatabase(analysed: const []));
    fakes = LyricsFakes(isOnlineOn: true);
    if (lrc != null) fakes.lrcFile(1, lrc);
    player = idlePlayer();
    await player.setQueue([queueItem(ids[0], title: madeUpTitles[0])], playWhenReady: false);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(DateTime(2026, 12, 27)).asClock),
          tuningProvider.overrideWithValue(const Tuning()),
          playerServiceProvider.overrideWithValue(player),
          libraryServiceProvider.overrideWithValue(FakeLibraryService()),
          nowPlayingHostProvider.overrideWithValue(RecordingNowPlayingHost()),
          aiEnabledProvider.overrideWithValue(true),
          ...fakes.overrides,
        ],
        child: themedApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  Navigator.of(context).push(NowPlayingPage.route(startsInLyrics: true)),
              child: const Text('Open'),
            ),
          ),
          locale: locale,
          textScale: textScale,
          disableAnimations: true,
        ),
      ),
    );
    final l10n = lookupAppLocalizations(locale);
    await tester.tap(find.text('Open'));
    await settleUntil(
      tester,
      () => isShown(found == null ? 'First made-up line' : l10n.lyricsFindOnline),
    );
    if (found == null) return;
    fakes.http.answer(200, found);
    await tester.ensureVisible(find.text(l10n.lyricsFindOnline));
    await tester.tap(find.text(l10n.lyricsFindOnline));
    await settleUntil(tester, () => isShown(l10n.lyricsWrong));
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
    player.dispose();
    fakes.dispose();
    await tester.pump(const Duration(seconds: 5)); // Lets message timers end.
  }

  final button = find.widgetWithText(TextButton, 'Wrong lyrics');

  testWidgets('lyrics from a .lrc file have no "Wrong lyrics"', (tester) async {
    await open(tester, lrc: madeUpLrc);
    expect(find.text('First made-up line'), findsOneWidget);
    expect(button, findsNothing);
    await finish(tester);
  });

  for (final (name, answer) in [
    ('timed', lrclibAnswer(synced: madeUpLrc)),
    ('untimed', lrclibAnswer(plain: madeUpPlain)),
  ]) {
    testWidgets('"Wrong lyrics" takes $name lyrics away, and Undo brings them back', (
      tester,
    ) async {
      await open(tester, found: answer);
      expect(find.text('First made-up line'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      await tester.tap(button);
      await settleUntil(tester, () => !isShown('First made-up line'));
      expect(find.text('First made-up line'), findsNothing);
      expect(button, findsNothing);
      expect(find.text('No lyrics for this song'), findsOneWidget);
      expect(find.text('Find lyrics online'), findsOneWidget);
      expect(find.text('LRCLIB has no lyrics for this song'), findsNothing);
      expect(find.text('Lyrics removed'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await settleUntil(tester, () => isShown('First made-up line'));
      expect(find.text('First made-up line'), findsOneWidget);
      expect(button, findsOneWidget);
      await finish(tester);
    });
  }

  testWidgets('Undo works after Now playing closed', (tester) async {
    await open(tester, found: lrclibAnswer(synced: madeUpLrc));
    await tester.tap(button);
    await settleUntil(tester, () => isShown('No lyrics for this song'));
    Navigator.of(tester.element(find.byType(NowPlayingPage))).pop();
    await settle(tester);
    expect(find.byType(NowPlayingPage), findsNothing);
    await tester.tap(find.text('Undo'));
    await settleUntil(tester, () => !isShown('Undo'));
    await tester.tap(find.text('Open'));
    await settleUntil(tester, () => isShown('First made-up line'));
    expect(find.text('First made-up line'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('on a full phone the lyrics stay and the failure is told', (tester) async {
    await open(tester, found: lrclibAnswer(synced: madeUpLrc));
    Directory('${fakes.folder.path}/${ids[0]}.json.tmp').createSync(); // Writing fails.
    await tester.tap(button);
    final saveFailed = lookupAppLocalizations(const Locale('en')).saveFailed;
    await settleUntil(tester, () => isShown(saveFailed));
    expect(find.text('First made-up line'), findsOneWidget);
    expect(find.text('Lyrics removed'), findsNothing);
    expect(find.text(saveFailed), findsOneWidget);
    await finish(tester);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    for (final size in const [Size(360, 740), Size(740, 360)]) {
      testWidgets('fits at 200% text in $locale on ${size.width.round()} dp', (tester) async {
        await open(
          tester,
          found: lrclibAnswer(plain: madeUpPlain),
          size: size,
          textScale: largeTextScale,
          locale: locale,
        );
        expect(tester.takeException(), isNull);
        final own = find.widgetWithText(TextButton, lookupAppLocalizations(locale).lyricsWrong);
        final box = tester.getRect(own);
        expect(box.height, greaterThanOrEqualTo(AppSizes.minTouchTarget));
        expect(box.left, greaterThanOrEqualTo(0));
        expect(box.right, lessThanOrEqualTo(size.width));
        expect(box.bottom, lessThanOrEqualTo(size.height));
        await finish(tester);
      });
    }
  }
}
