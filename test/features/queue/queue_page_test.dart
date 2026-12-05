import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/features/queue/queue_page.dart';

import '../../core/ui_test_kit.dart';
import '../player_bar/player_test_kit.dart';
import 'queue_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  /// Seeds the library, runs [play] on it, pauses (so the playing bars stand still) and shows
  /// the Queue page at 412 dp.
  Future<PlayerHarness> showQueue(
    WidgetTester tester, {
    required Future<void> Function(PlayerHarness h) play,
    int songCount = 10,
    int? pageSize,
    bool isAiOn = true,
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester);
    final h = (await tester.runAsync(() async {
      final h = await startQueueHarness(
        songCount: songCount,
        pageSize: pageSize,
        isAiOn: isAiOn,
      );
      await play(h);
      await h.player.pause();
      return h;
    }))!;
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: themedApp(
          const QueuePage(),
          brightness: brightness,
          textScale: textScale,
        ),
      ),
    );
    await settle(tester);
    return h;
  }

  /// Plays 10 songs, then Play next on two of them: Now playing, "Added by you" (2), Up next.
  Future<void> playWithTwoAdded(PlayerHarness h) async {
    await h.controller.playSongs(h.songIds, listName: 'Rainy Day Mix');
    await h.controller.playNext(h.songIds[7]);
    await h.controller.playNext(h.songIds[6]);
  }

  for (final variant in themeVariants) {
    testWidgets('Queue in ${variant.name}', (tester) async {
      await showQueue(
        tester,
        play: playWithTwoAdded,
        pageSize: 3,
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      expect(find.text('NOW PLAYING'), findsOneWidget);
      expect(find.text('Paper Lanterns'), findsOneWidget);
      expect(find.text('Playing from Rainy Day Mix'), findsOneWidget);
      expect(find.text('Shuffle'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget, reason: 'the shuffle kind');
      await expectAccessibleTapTargets(tester);

      await tester.scrollUntilVisible(
        find.text('Added by you · play next'),
        200,
      );
      // Salt Kite: the "Added by you" badge sits before its artist.
      expect(find.text('Added by you'), findsNWidgets(2));
      await tester.scrollUntilVisible(
        find.text('Then from Rainy Day Mix'),
        200,
      );
      expect(find.text('7 songs'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('4 more songs · Show 3 more'),
        200,
      );
      await tester.pumpAndSettle();
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('Show more uses the tuned page size', (tester) async {
    await showQueue(tester, play: playWithTwoAdded, pageSize: 3);
    expect(find.text('Velvet Tram'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('4 more songs · Show 3 more'),
      200,
    );
    await tester.tap(find.text('4 more songs · Show 3 more'));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('1 more song · Show 3 more'),
      200,
    );
    expect(find.text('Velvet Tram'), findsOneWidget);
  });

  testWidgets('the Shuffle row shows the kind and opens the Shuffle sheet', (
    tester,
  ) async {
    final h = await showQueue(tester, play: playWithTwoAdded);
    expect(find.text('Off'), findsOneWidget);

    await tester.tap(find.text('Shuffle'));
    await settle(tester);
    expect(h.host.calls, ['chooseShuffle']);

    // Shuffle by similarity orders the songs in a background isolate: real time, not fake.
    await tester.runAsync(
      () => h.controller.setShuffle(ShuffleKind.similarity),
    );
    await settle(tester);
    expect(find.text('Shuffle by similarity'), findsOneWidget);
    expect(find.text('Off'), findsNothing);
  });

  testWidgets('a queue with only the current song shows Nothing up next', (
    tester,
  ) async {
    await showQueue(
      tester,
      play: (h) =>
          h.controller.playSongs([h.songIds[0]], listName: 'Rainy Day Mix'),
    );
    expect(find.text('Nothing up next'), findsOneWidget);
    expect(find.text('When this song ends, the music stops.'), findsOneWidget);
    expect(find.text('Play more like this'), findsOneWidget);
    await expectAccessibleTapTargets(tester);
  });

  testWidgets(
    'the empty queue\'s Shuffle your library opens the Shuffle sheet',
    (tester) async {
      final h = await showQueue(
        tester,
        songCount: 4,
        play: (h) =>
            h.controller.playSongs([h.songIds[0]], listName: 'Rainy Day Mix'),
      );
      expect(
        find.text('Shuffle fills the queue from your whole library.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Shuffle your library'));
      await settle(tester);

      expect(h.host.calls, ['chooseShuffle']);
    },
  );

  testWidgets('with AI off, the empty queue has no Play more like this', (
    tester,
  ) async {
    await showQueue(
      tester,
      play: (h) =>
          h.controller.playSongs([h.songIds[0]], listName: 'Rainy Day Mix'),
      isAiOn: false,
    );
    expect(find.text('Nothing up next'), findsOneWidget);
    expect(find.text('Play more like this'), findsNothing);
  });

  testWidgets('⋮ › Remove shows a snackbar whose Undo puts the song back', (
    tester,
  ) async {
    final h = await showQueue(
      tester,
      songCount: 4,
      play: (h) => h.controller.playSongs(h.songIds, listName: 'Rainy Day Mix'),
    );
    final ids = h.songIds;
    await tester.tap(find.byTooltip('More for Blue Static'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await settle(tester);

    expect(h.host.calls, ['removeAt(1)']);
    expect(h.queue, [ids[0], ids[2], ids[3]]);
    expect(find.text('Blue Static'), findsNothing);
    expect(find.text("Removed 'Blue Static'"), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(h.queue, ids);
    expect(find.text('Blue Static'), findsOneWidget);
  });
}

/// Lets the in-memory database and the fake player's events finish, then settles frames.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }
}
