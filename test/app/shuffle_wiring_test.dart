import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/shuffle_wiring.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/data/analysis/analysis_running.dart';

import '../core/ui_test_kit.dart';
import '../features/analysis_fakes.dart';
import '../features/player_bar/player_test_kit.dart';

/// Runs [onFirstUse] when a shuffled order starts being worked out.
class _HookedRandom implements Random {
  final Random _random = Random(7);
  void Function()? onFirstUse;

  @override
  int nextInt(int max) {
    final hook = onFirstUse;
    onFirstUse = null;
    hook?.call();
    return _random.nextInt(max);
  }

  @override
  double nextDouble() => _random.nextDouble();

  @override
  bool nextBool() => _random.nextBool();
}

void main() {
  setUpAll(loadAppFonts);

  late PlayerHarness h;

  ShuffleFlow flow() => h.container.read(shuffleFlowProvider);

  /// The player harness inside an app whose root navigator is the one the flow shows its
  /// sheets and snackbars on. Returns a context below the navigator.
  Future<BuildContext> start(
    WidgetTester tester, {
    int songCount = 8,
    bool isAiOn = true,
    Random? random,
    List<Override> overrides = const [],
  }) async {
    usePhoneWindow(tester);
    h = (await tester.runAsync(
      () => PlayerHarness.start(
        songCount: songCount,
        random: random,
        overrides: [aiEnabledProvider.overrideWithValue(isAiOn), ...overrides],
      ),
    ))!;
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: MaterialApp(
          navigatorKey: h.container.read(rootNavigatorKeyProvider),
          theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: SizedBox.expand()),
        ),
      ),
    );
    return tester.element(find.byType(SizedBox).last);
  }

  /// Runs [change] in real time (drift and isolates), then lets the UI catch up. A snackbar
  /// still on screen is removed first: replacing it in real time would finish its exit
  /// animation outside the test.
  Future<void> run(WidgetTester tester, Future<void> Function() change) async {
    final root = h.container.read(rootNavigatorKeyProvider).currentContext!;
    ScaffoldMessenger.of(root).removeCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.runAsync(change);
    await tester.pumpAndSettle();
  }

  group('a list page\'s Shuffle tap', () {
    testWidgets('plays only that list, shuffled, and says what it shuffles with Options', (
      tester,
    ) async {
      final context = await start(tester);
      final list = h.songIds.sublist(0, 5);
      await run(
        tester,
        () =>
            flow().shuffleList(context, list, listName: 'Late night', source: ListSource.playlist),
      );
      expect(h.queue, unorderedEquals(list));
      expect(h.player.state.currentIndex, 0, reason: 'the whole list follows');
      expect(h.session.listName, 'Late night');
      expect(h.session.shuffleKind, ShuffleKind.random);
      expect(h.session.isWholeLibrary, isFalse);
      expect(h.session.source, ListSource.playlist);
      expect(find.text('Shuffling 5 songs from playlist “Late night”'), findsOneWidget);
      expect(find.text('Options'), findsOneWidget);

      // Options opens the sheet for what plays now, and the sheet clears the snackbar.
      await tester.tap(find.text('Options'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
      expect(find.text('Playing from Late night. Changes what plays next.'), findsOneWidget);
      expect(find.text('Shuffles the 5 songs in Late night'), findsOneWidget);
      expect(find.textContaining('Shuffling'), findsNothing);
    });

    testWidgets('Library › Songs with no filter is the whole library', (tester) async {
      final context = await start(tester);
      await run(
        tester,
        () =>
            flow().shuffleList(context, h.songIds, listName: 'Whole library', isWholeLibrary: true),
      );
      expect(h.queue, unorderedEquals(h.songIds));
      expect(h.session.isWholeLibrary, isTrue);
      expect(h.session.listName, 'Whole library');
    });
  });

  group('a song removed from the queue is not counted', () {
    Future<void> startAndRemove(WidgetTester tester, List<int> list, ListSource source) async {
      await run(tester, () async {
        await h.controller.playSongs(list, listName: 'Track Order', source: source);
        await h.controller.removeAt(2);
        await flow().tapShuffle();
      });
    }

    testWidgets('album', (tester) async {
      await start(tester);
      await startAndRemove(tester, h.songIds.sublist(0, 4), ListSource.album);
      expect(find.textContaining('Shuffling 3 songs from album “Track Order”'), findsOneWidget);
    });

    testWidgets('whole library', (tester) async {
      await start(tester);
      await startAndRemove(tester, h.songIds, ListSource.library);
      expect(find.textContaining('Shuffling 7 songs from your library'), findsOneWidget);
    });
  });

  testWidgets('▾ opens the list sheet; Play starts the picked kind', (tester) async {
    final context = await start(tester);
    final list = h.songIds.sublist(0, 3);
    final done = flow().shuffleList(context, list, listName: 'Late night', withOptions: true);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(find.text('Start Late night in a new order.'), findsOneWidget);
    expect(
      find.text('None of these songs are analysed yet.'),
      findsNothing,
      reason: 'no song is analysed at all, so the library-wide reason shows',
    );
    expect(
      find.text('Needs song analysis. No songs are analysed yet. Start it in Settings.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Play'));
    await tester.runAsync(() => done);
    await tester.pumpAndSettle();
    expect(h.queue, unorderedEquals(list));
    expect(h.session.shuffleKind, ShuffleKind.random);
  });

  // Review R2-E10: while the phone analysed its first songs, the sheet said to start it.
  testWidgets('while analysis runs and no song is saved yet, the sheet says analysis has started', (
    tester,
  ) async {
    final analysis = FakeAnalysis(
      const AnalysisProgress(activity: AnalysisActivity.running, analysedCount: 3, songCount: 8),
    );
    final context = await start(tester, overrides: analysis.overrides);
    unawaited(
      flow().shuffleList(
        context,
        h.songIds.sublist(0, 3),
        listName: 'Late night',
        withOptions: true,
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Needs song analysis. Analysis has started; this works once the first batch of songs '
        'is ready.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Start it in Settings'), findsNothing);
  });

  group('Now playing\'s tap goes round', () {
    Future<void> playLateNight(WidgetTester tester, {Set<int>? untagged}) =>
        tester.runAsync(() async {
          if (untagged != null) {
            await seedClusterEmbeddings(h, clusterCount: 2, untaggedIndexes: untagged);
          }
          await h.controller.playSongs(h.songIds, listName: 'Late night');
        });

    testWidgets('Off → Shuffle → Shuffle by similarity → Off, each message saying what it is', (
      tester,
    ) async {
      await start(tester);
      await playLateNight(tester, untagged: const {});

      await run(tester, () => flow().tapShuffle());
      expect(h.session.shuffleKind, ShuffleKind.random);
      expect(h.queue, isNot(h.songIds));
      expect(
        find.text('Shuffling 8 songs from “Late night” · Tap again for Shuffle by similarity'),
        findsOneWidget,
      );
      expect(find.text('Options'), findsOneWidget);

      await run(tester, () => flow().tapShuffle());
      expect(h.session.shuffleKind, ShuffleKind.similarity);
      expect(
        find.text('Shuffle by similarity · Each next song sounds like the one before.'),
        findsOneWidget,
        reason: 'every song is analysed, so nothing is added about the rest',
      );
      expect(find.text('Options'), findsOneWidget);

      await run(tester, () => flow().tapShuffle());
      expect(h.session.shuffleKind, ShuffleKind.off);
      expect(h.queue, h.songIds);
      expect(find.text('Shuffle off · back to the list order'), findsOneWidget);
      expect(find.text('Options'), findsNothing);
    });

    testWidgets('with some songs not analysed, the message says how many are', (tester) async {
      await start(tester);
      await playLateNight(tester, untagged: const {5, 6});
      await run(tester, () => flow().tapShuffle());
      await run(tester, () => flow().tapShuffle());
      expect(h.session.shuffleKind, ShuffleKind.similarity);
      expect(
        find.text(
          'Shuffle by similarity · Each next song sounds like the one before. '
          '6 of 8 are analysed; the rest play after them.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('with no song analysed, Shuffle by similarity is left out of the round', (
      tester,
    ) async {
      await start(tester);
      await playLateNight(tester);
      await run(tester, () => flow().tapShuffle());
      expect(h.session.shuffleKind, ShuffleKind.random);
      expect(find.text('Shuffling 8 songs from “Late night”'), findsOneWidget);
      expect(find.textContaining('Tap again'), findsNothing);

      await run(tester, () => flow().tapShuffle());
      expect(h.session.shuffleKind, ShuffleKind.off);
    });

    testWidgets('with the AI features off, Shuffle by similarity is left out too', (tester) async {
      await start(tester, isAiOn: false);
      await playLateNight(tester, untagged: const {});
      await run(tester, () => flow().tapShuffle());
      expect(find.textContaining('Tap again'), findsNothing);
      await run(tester, () => flow().tapShuffle());
      expect(h.session.shuffleKind, ShuffleKind.off);
    });

    testWidgets('goes the same round as the notification\'s button', (tester) async {
      await start(tester);
      await playLateNight(tester, untagged: const {});
      final seen = <ShuffleKind>[];
      for (var i = 0; i < 3; i++) {
        final notificationNext = (await tester.runAsync(() => flow().kindAfterTap()))!;
        await run(tester, () => flow().tapShuffle());
        expect(h.session.shuffleKind, notificationNext);
        seen.add(h.session.shuffleKind);
      }
      expect(seen, [ShuffleKind.random, ShuffleKind.similarity, ShuffleKind.off]);

      // And the notification's tap goes on from where the player's button left it.
      await run(tester, () => flow().tapShuffle());
      await run(tester, () => flow().onNotificationTap());
      expect(h.session.shuffleKind, ShuffleKind.similarity);
    });
  });

  group('no message when another list started while the order was worked out:', () {
    final entries = <String, Future<void> Function(BuildContext context)>{
      'a list page': (context) =>
          flow().shuffleList(context, h.songIds.sublist(0, 5), listName: 'Night Drive'),
      'Now playing\'s button': (_) => flow().tapShuffle(),
      'the notification\'s button': (_) => flow().onNotificationTap(),
      'the empty Queue\'s Shuffle whole library': (context) => flow().shuffleWholeLibrary(context),
    };
    for (final MapEntry(key: name, value: shuffle) in entries.entries) {
      testWidgets(name, (tester) async {
        final random = _HookedRandom();
        final context = await start(tester, random: random);
        await tester.runAsync(
          () => h.controller.playSongs(h.songIds.sublist(0, 3), listName: 'Late night'),
        );
        late Future<void> other;
        // The widget's Shuffle all.
        random.onFirstUse = () => other = h.controller.adoptServiceShuffleAll(listName: 'Widget');
        await run(tester, () async {
          await shuffle(context);
          await other;
        });
        expect(h.session.listName, 'Widget');
        expect(find.byType(SnackBar), findsNothing);
      });
    }
  });

  group('AI features turned off', () {
    testWidgets('Shuffle by similarity becomes plain Shuffle and says so', (tester) async {
      await start(tester);
      await tester.runAsync(() async {
        await seedClusterEmbeddings(h, clusterCount: 2);
        await h.controller.playSongs(h.songIds, listName: 'Late night');
        await h.controller.setShuffle(ShuffleKind.similarity);
      });
      await run(tester, () => flow().onAiTurnedOff());
      expect(h.session.shuffleKind, ShuffleKind.random);
      expect(h.queue.toSet(), h.songIds.toSet());
      expect(
        find.text('AI features off, so Shuffle by similarity is now plain Shuffle'),
        findsOneWidget,
      );
    });

    testWidgets('plain Shuffle and Off stay as they are', (tester) async {
      await start(tester);
      await tester.runAsync(() async {
        await h.controller.playSongs(h.songIds, listName: 'Late night');
        await h.controller.setShuffle(ShuffleKind.random);
      });
      final queue = [...h.queue];
      await run(tester, () => flow().onAiTurnedOff());
      expect(h.session.shuffleKind, ShuffleKind.random);
      expect(h.queue, queue);
      expect(find.textContaining('AI features off'), findsNothing);
    });

    testWidgets('the sheet says similarity needs the AI features', (tester) async {
      final context = await start(tester, isAiOn: false);
      await tester.runAsync(() async {
        await seedClusterEmbeddings(h, clusterCount: 2);
        await h.controller.playSongs(h.songIds, listName: 'Late night');
      });
      unawaited(flow().changeShuffle(context));
      // The isolate that loads the sound data reads the test's own database, a frame a query.
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
        await tester.pump(const Duration(milliseconds: 1));
      }
      await tester.pumpAndSettle();
      expect(find.text('Needs AI features. They are off in Settings.'), findsOneWidget);
    });
  });

  testWidgets('the empty queue\'s Shuffle whole library keeps the song and '
      'fills the queue from the library', (tester) async {
    final context = await start(tester);
    await tester.runAsync(() => h.controller.playSongs([h.songIds[2]], listName: 'Late night'));
    await run(tester, () => flow().shuffleWholeLibrary(context));
    expect(h.queue.first, h.songIds[2]);
    expect(h.queue.toSet(), h.songIds.toSet());
    expect(h.session.listName, 'Whole library');
    expect(h.session.isWholeLibrary, isTrue);
    expect(h.session.source, ListSource.library);
    expect(find.text('Shuffling all 8 songs in your library'), findsOneWidget);
  });

  // Each queue command reaches the phone's media notification: these must cost the
  // same few calls at any queue size.
  testWidgets('600 songs: each tap of the round and the AI-off fallback cost '
      'at most three player calls', (tester) async {
    await start(tester, songCount: 600);
    await tester.runAsync(() async {
      await seedClusterEmbeddings(h, clusterCount: 3);
      await h.controller.playSongs(h.songIds, listName: 'Late night', startIndex: 1);
    });
    Future<int> commandsFor(Future<void> Function() change) async {
      final before = h.player.commandCount;
      await run(tester, change);
      return h.player.commandCount - before;
    }

    expect(await commandsFor(() => flow().tapShuffle()), 3);
    expect(await commandsFor(() => flow().tapShuffle()), 3);
    expect(h.session.shuffleKind, ShuffleKind.similarity);
    // Off has nothing to work out: it reads the state once.
    expect(await commandsFor(() => flow().tapShuffle()), 2);
    expect(h.session.shuffleKind, ShuffleKind.off);
    await tester.runAsync(() => h.controller.setShuffle(ShuffleKind.similarity));
    expect(await commandsFor(() => flow().onAiTurnedOff()), 3);
    expect(h.queue.toSet(), h.songIds.toSet());
    expect(h.player.state.currentSongId, h.songIds[1]);
  });
}
