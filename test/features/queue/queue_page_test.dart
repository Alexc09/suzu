import 'dart:math' show Random;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/opened_files.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/core/widgets/playing_indicator.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/queue/queue_now_playing_card.dart';
import 'package:music_player/features/queue/queue_page.dart';
import 'package:music_player/features/queue/queue_row.dart';
import 'package:music_player/features/queue/queue_view_model.dart';
import 'package:music_player/platform/models.dart';

import '../../core/double_tap.dart';
import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart' show axisEmbedding, seedAnalysis;
import '../delete_test_kit.dart';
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
    List<Override> overrides = const [],
  }) async {
    usePhoneWindow(tester);
    final h = (await tester.runAsync(() async {
      final h = await startQueueHarness(songCount: songCount, pageSize: pageSize, isAiOn: isAiOn);
      await play(h);
      await h.player.pause();
      return h;
    }))!;
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: ProviderScope(
          overrides: overrides,
          child: themedApp(const QueuePage(), brightness: brightness, textScale: textScale),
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
      expect(find.text('Shuffle is off'), findsOneWidget);
      expect(find.text('Songs play in list order'), findsOneWidget);
      await expectAccessibleTapTargets(tester);

      await tester.scrollUntilVisible(find.text('2 songs · play next'), 200);
      // The heading only: Play next rows carry no tag of their own.
      expect(find.text('Added by you'), findsOneWidget);
      expect(find.text('Clear'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Then from Rainy Day Mix'), 200);
      expect(find.text('7 songs'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Show 3 more'), 200);
      expect(find.text('4 more songs'), findsOneWidget);
      await tester.pumpAndSettle();
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('Show more uses the tuned page size', (tester) async {
    await showQueue(tester, play: playWithTwoAdded, pageSize: 3);
    expect(find.text('Velvet Tram'), findsNothing);
    await tester.scrollUntilVisible(find.text('Show 3 more'), 200);
    await tester.tap(find.text('Show 3 more'));
    await settle(tester);
    // One song is left, so the card offers one, not the page size.
    await tester.scrollUntilVisible(find.text('Show 1 more'), 200);
    expect(find.text('1 more song'), findsOneWidget);
    expect(find.text('Velvet Tram'), findsOneWidget);
  });

  testWidgets('screen reader: a song and the Shuffle row are buttons, the ⋮ is its own', (
    tester,
  ) async {
    await showQueue(tester, play: playWithTwoAdded);
    expect(
      tester.getSemantics(find.text('Shuffle is off')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    final row = find.byType(QueueRow).first;
    final song = tester.getSemantics(
      find.descendant(of: row, matching: find.byType(QueueSongMain)),
    );
    final more = tester.getSemantics(find.descendant(of: row, matching: find.byType(IconButton)));
    expect(song, isSemantics(isButton: true, hasTapAction: true));
    expect(more, isSemantics(isButton: true, hasTapAction: true));
    expect(more.id, isNot(song.id));
  });

  testWidgets('the Shuffle row says what is on and opens the Shuffle sheet', (tester) async {
    final h = await showQueue(tester, play: playWithTwoAdded);
    expect(find.text('Shuffle is off'), findsOneWidget);

    await tester.tap(find.text('Shuffle is off'));
    await settle(tester);
    expect(h.host.calls, ['chooseShuffle']);

    await h.controller.setShuffle(ShuffleKind.random);
    await settle(tester);
    expect(find.text('Shuffle is on'), findsOneWidget);
    expect(find.text('Random order'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('7 songs · shuffled'), 200);

    // Shuffle by similarity orders the songs in a background isolate: real time, not fake.
    await tester.runAsync(() => h.controller.setShuffle(ShuffleKind.similarity));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('7 songs · shuffled by similarity'), -200);
    await tester.scrollUntilVisible(find.text('Shuffle by similarity is on'), -200);
    expect(find.text('Each next song sounds like the one before'), findsOneWidget);
  });

  testWidgets('the Now playing card keeps the design\'s 14 dp between the title and the bars', (
    tester,
  ) async {
    await showQueue(
      tester,
      play: (h) => h.controller.playSongs([h.songIds[0]], listName: 'Rainy Day Mix'),
    );
    final card = find.byType(QueueNowPlayingCard);
    final bars = find.descendant(of: card, matching: find.byType(PlayingIndicator));
    final titleColumn = find.ancestor(of: find.byType(Text), matching: find.byType(Expanded));
    final columnRight = tester
        .getRect(find.descendant(of: card, matching: titleColumn).first)
        .right;
    expect(tester.getRect(bars).left - columnRight, 14);
    // Paused: the bars are hidden but keep their place.
    expect(
      tester.widget<Visibility>(find.ancestor(of: bars, matching: find.byType(Visibility))).visible,
      isFalse,
    );
  });

  testWidgets('"Unknown Artist" and "<unknown>" tags show as "Unknown artist", as on Library, '
      'and go to the media notification as no artist (R2-F09)', (tester) async {
    final h = await showQueue(
      tester,
      play: (h) async {
        await h.db.customStatement(
          "UPDATE songs SET artist = 'Unknown Artist' WHERE id = ${h.songIds[0]}",
        );
        await h.db.customStatement(
          "UPDATE songs SET artist = '<unknown>' WHERE id = ${h.songIds[1]}",
        );
        await h.controller.playSongs([h.songIds[0], h.songIds[1]], listName: 'Rainy Day Mix');
      },
    );
    // The Now playing card and the Up next row.
    expect(find.text('Unknown artist'), findsNWidgets(2));
    expect(find.text('Unknown Artist'), findsNothing);
    expect(find.text('<unknown>'), findsNothing);
    expect([for (final item in h.player.queue) item.artist], ['', '']);
  });

  testWidgets('a queue with only the current song shows Nothing up next', (tester) async {
    await showQueue(
      tester,
      play: (h) => h.controller.playSongs([h.songIds[0]], listName: 'Rainy Day Mix'),
    );
    expect(find.text('Nothing up next'), findsOneWidget);
    expect(find.text('When this song ends, the music stops.'), findsOneWidget);
    expect(find.text('Play more like this'), findsOneWidget);
    await expectAccessibleTapTargets(tester);
  });

  testWidgets('the empty queue\'s Shuffle whole library plays every song after this one', (
    tester,
  ) async {
    final h = await showQueue(
      tester,
      songCount: 4,
      play: (h) => h.controller.playSongs([h.songIds[0]], listName: 'Rainy Day Mix'),
    );
    expect(
      find.text(
        'Shuffle whole library plays all 4 songs in random order. More '
        'like this adds songs that sound like this one.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Shuffle whole library'));
    await settle(tester);

    expect(h.host.calls, ['shuffleWholeLibrary']);
    expect(h.queue.first, h.songIds[0]);
    expect(h.queue.toSet(), h.songIds.toSet());
    expect(find.text('Shuffle is on'), findsOneWidget);
  });

  for (final (name, analysedFrom, isBroken, message) in [
    ('adds songs', 0, false, null),
    (
      'says that nothing sounds close to a song without AI results',
      1,
      false,
      'No other songs in your library sound close to this one yet.',
    ),
    ('says that the search failed', 0, true, "Couldn't find songs like this one. Try again later."),
  ]) {
    testWidgets('Play more like this in the empty queue $name', (tester) async {
      final h = await showQueue(
        tester,
        play: (h) async {
          final db = h.container.read(databaseProvider);
          await db.customStatement('DELETE FROM song_analysis');
          for (final (i, id) in h.songIds.indexed.skip(analysedFrom)) {
            await seedAnalysis(db, id, embedding: axisEmbedding(0, Random(i)));
          }
          await h.controller.playSongs([h.songIds[0]], listName: 'Rainy Day Mix');
          if (isBroken) await db.customStatement('ALTER TABLE play_events RENAME TO gone');
        },
      );
      await tester.tap(find.text('Play more like this'));
      // The search runs in a background isolate.
      for (var i = 0; i < 100 && h.queue.length == 1; i++) {
        if (message != null && find.text(message).evaluate().isNotEmpty) break;
        await settle(tester);
      }
      expect(h.queue.length > 1, message == null);
      if (message != null) expect(find.text(message), findsOneWidget);
    });
  }

  testWidgets('with AI off, the empty queue has no Play more like this', (tester) async {
    await showQueue(
      tester,
      play: (h) => h.controller.playSongs([h.songIds[0]], listName: 'Rainy Day Mix'),
      isAiOn: false,
    );
    expect(find.text('Nothing up next'), findsOneWidget);
    expect(find.text('Play more like this'), findsNothing);
    expect(find.text('Shuffle whole library plays all 10 songs in random order.'), findsOneWidget);
  });

  testWidgets('⋮ › Remove shows a snackbar whose Undo puts the song back', (tester) async {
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
    expect(find.text('Removed “Blue Static”'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(h.queue, ids);
    expect(find.text('Blue Static'), findsOneWidget);
  });

  testWidgets('⋮ › Play next names the song in its snackbar, like Remove does', (tester) async {
    await showQueue(
      tester,
      songCount: 4,
      play: (h) => h.controller.playSongs(h.songIds, listName: 'Rainy Day Mix'),
    );
    await tester.tap(find.byTooltip('More for Neon Orchard'));
    await pumpMessage(tester);
    await tester.tap(find.text('Play next'));
    await settle(tester);
    expect(find.text('“Neon Orchard” plays next'), findsOneWidget);
  });

  testWidgets('History opens above Now playing; a tap plays that song again', (tester) async {
    final h = await showQueue(
      tester,
      play: (h) => h.controller.playSongs(h.songIds, listName: 'Rainy Day Mix', startIndex: 2),
    );
    final history = find.text('2 songs before this one');
    expect(history, findsOneWidget);
    expect(find.text('Paper Lanterns'), findsNothing, reason: 'History starts closed');
    final card = find.byType(QueueNowPlayingCard);
    expect(tester.getRect(history).bottom, lessThan(tester.getRect(card).top));

    await tester.tap(history);
    await settle(tester);
    expect(find.text('Paper Lanterns'), findsOneWidget);
    expect(find.text('Blue Static'), findsOneWidget);
    // Oldest first, above the card.
    expect(
      tester.getRect(find.text('Paper Lanterns')).top,
      lessThan(tester.getRect(find.text('Blue Static')).top),
    );
    expect(tester.getRect(find.text('Blue Static')).bottom, lessThan(tester.getRect(card).top));
    await expectAccessibleTapTargets(tester);

    await tester.tap(find.text('Blue Static'));
    await settle(tester);
    expect(h.player.state.currentSongId, h.songIds[1]);
    expect(find.text('1 song before this one'), findsOneWidget);
  });

  testWidgets('the first song shows a greyed "No songs before this one"', (tester) async {
    await showQueue(
      tester,
      play: (h) => h.controller.playSongs(h.songIds, listName: 'Rainy Day Mix'),
    );
    expect(find.text('No songs before this one'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('No songs before this one')),
      isSemantics(label: 'No songs before this one', isButton: false, hasTapAction: false),
    );
    await tester.tap(find.text('No songs before this one'));
    await settle(tester);
    expect(find.text('No songs before this one'), findsOneWidget);
  });

  testWidgets('Clear empties "Added by you"; Undo puts the songs back', (tester) async {
    final h = await showQueue(tester, play: playWithTwoAdded);
    final before = h.queue;
    await tester.scrollUntilVisible(find.text('Clear'), 200);
    await tester.tap(find.text('Clear'));
    await settle(tester);
    expect(find.text('Cleared 2 songs you added'), findsOneWidget);
    expect(find.text('2 songs · play next'), findsNothing);
    expect(h.queue, hasLength(before.length - 2));

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(h.queue, before);
    await tester.scrollUntilVisible(find.text('2 songs · play next'), 200);
  });

  testWidgets('a double tap on a song plays that song, not the one that comes there', (
    tester,
  ) async {
    final h = await showQueue(
      tester,
      play: (h) => h.controller.playSongs(h.songIds, listName: 'Rainy Day Mix'),
    );
    await doubleTap(tester, find.byType(QueueRow).at(1));
    await settle(tester);
    expect(h.player.state.currentSongId, h.songIds[2]);
  });

  for (final button in ['Clear', 'Show 3 more']) {
    testWidgets('a double tap on "$button" plays no song and opens nothing', (tester) async {
      final h = await showQueue(tester, play: playWithTwoAdded, pageSize: 3);
      final playing = h.player.state.currentSongId;
      await tester.scrollUntilVisible(find.text(button), 200);
      await tester.pumpAndSettle();
      final opened = find.byType(ModalBarrier, skipOffstage: false).evaluate().length;
      await doubleTap(tester, find.text(button));
      await settle(tester);
      expect(find.text(button), findsNothing);
      expect(h.player.state.currentSongId, playing);
      expect(find.byType(ModalBarrier, skipOffstage: false), findsNWidgets(opened));
      expect(h.host.calls, isNot(contains('chooseShuffle')));
    });
  }

  test('the Removed pop-up cuts titles past 28 characters', () {
    expect(shortSnackTitle('Blue Static'), 'Blue Static');
    expect(shortSnackTitle('a' * 28), 'a' * 28);
    expect(shortSnackTitle('${'a' * 27}bc'), '${'a' * 27}…');
  });

  testWidgets('⋮ › Delete from phone (last) passes the song with no list place', (tester) async {
    final deletes = DeleteRecorder();
    final h = await showQueue(
      tester,
      songCount: 4,
      play: (h) => h.controller.playSongs(h.songIds, listName: 'Rainy Day Mix'),
      overrides: [deletes.override],
    );
    await tester.tap(find.byTooltip('More for Blue Static'));
    await tester.pumpAndSettle();
    expect(openMenuLabels().last, 'Delete from phone');
    await tester.tap(find.text('Delete from phone'));
    await settle(tester);
    expect(deletes.calls, [
      '${[h.songIds[1]]} place:none',
    ]);
    expect(h.host.calls, isEmpty, reason: 'the queue itself is not changed here');
  });

  for (final (name, id, delete) in [
    ('a song offers Delete from phone', 1, findsOneWidget),
    ('a file that another app opened does not', -1, findsNothing),
  ]) {
    testWidgets('⋮ of $name', (tester) async {
      final song = songOfOpenedFile(OpenedFile(songId: id, title: 'Paper Boats'));
      await tester.pumpWidget(
        ProviderScope(
          child: themedApp(
            Scaffold(
              body: ReorderableListView(
                buildDefaultDragHandles: false,
                onReorderItem: (_, _) {},
                children: [
                  QueueRow(
                    key: const ValueKey('row'),
                    index: 0,
                    entry: QueueEntry(queueIndex: 0, song: song),
                    onTap: () {},
                    onRemove: () {},
                    onPlayNext: () {},
                    onDelete: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('More for Paper Boats'));
      await tester.pumpAndSettle();
      expect(find.text('Play next'), findsOneWidget);
      expect(find.text('Delete from phone'), delete);
    });
  }
}

/// Lets the in-memory database and the fake player's events finish, then settles frames.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
  }
}
