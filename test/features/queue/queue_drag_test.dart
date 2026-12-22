import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/features/queue/queue_page.dart';
import 'package:music_player/features/queue/queue_row.dart';

import '../../core/ui_test_kit.dart';
import '../player_bar/player_test_kit.dart';
import 'queue_test_kit.dart';

/// Lets the futures of the database and the fake player finish, and the frames that follow.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
  }
}

void main() {
  setUpAll(loadAppFonts);

  Future<PlayerHarness> show(WidgetTester tester, List<int> Function(PlayerHarness h) list) async {
    usePhoneWindow(tester);
    final h = (await tester.runAsync(() async {
      // Up next shows 4 songs here and more are hidden, as 30 of a long list in the app.
      final h = await startQueueHarness(songCount: 10, pageSize: 4);
      await h.controller.playSongs(list(h), listName: 'Rainy Day Mix');
      await h.player.pause();
      return h;
    }))!;
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      UncontrolledProviderScope(container: h.container, child: themedApp(const QueuePage())),
    );
    await settle(tester);
    return h;
  }

  // Up next: Blue Static, Quiet Harbour, Neon Orchard, Velvet Tram, then hidden songs.
  for (final (meanwhile, rows, above) in [
    ('nothing', 1, 'Neon Orchard'),
    ('next song', 1, 'Neon Orchard'),
    ('next song', 2, 'Velvet Tram'),
    ('next song', 3, 'Velvet Tram'),
    ('dragged song starts', 1, null),
    ('dragged song removed', 1, null),
  ]) {
    testWidgets('a dragged song is the one that moves ($meanwhile, $rows lower)', (tester) async {
      final h = await show(tester, (h) => h.songIds);
      final ids = h.songIds;
      const dragged = 'Quiet Harbour';
      final row = find.ancestor(of: find.text(dragged), matching: find.byType(QueueRow));
      await tester.scrollUntilVisible(find.text('Velvet Tram'), 100);
      await settle(tester);
      final rowHeight = tester.getSize(row).height;
      final handle = find.descendant(of: row, matching: find.byIcon(AppIcons.dragIndicator));
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 4; i++) {
        await gesture.moveBy(const Offset(0, 10));
        await tester.pump(const Duration(milliseconds: 50));
      }
      if (meanwhile != 'nothing') {
        await tester.runAsync(
          () => switch (meanwhile) {
            'next song' => h.player.skipToNext(),
            'dragged song starts' => h.player.skipToIndex(2),
            _ => h.player.removeItem(2),
          },
        );
        await settle(tester);
      }
      for (var i = 0; i < 4 * rows; i++) {
        await gesture.moveBy(Offset(0, (rowHeight - 20 / rows) / 4));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.up();
      await settle(tester);
      expect(tester.takeException(), isNull);
      final expected = [...harnessTitles];
      if (above != null) {
        expected
          ..remove(dragged)
          ..insert(expected.indexOf(above) + 1, dragged);
      } else if (meanwhile == 'dragged song removed') {
        expected.remove(dragged);
      }
      expect([for (final id in h.queue) harnessTitles[ids.indexOf(id)]], expected);
      // The page follows the queue again: the current song is not among the next ones.
      final rowTitles = [
        for (final row in tester.widgetList<QueueRow>(find.byType(QueueRow))) row.entry.song.title,
      ];
      expect(rowTitles, isNot(contains(expected[h.player.state.currentIndex])));
    });
  }

  testWidgets('a cancelled drag moves nothing, and the page follows the queue again', (
    tester,
  ) async {
    final h = await show(tester, (h) => h.songIds);
    final row = find.ancestor(of: find.text('Quiet Harbour'), matching: find.byType(QueueRow));
    await tester.scrollUntilVisible(find.text('Velvet Tram'), 100);
    await settle(tester);
    final handle = find.descendant(of: row, matching: find.byIcon(AppIcons.dragIndicator));
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(h.player.skipToNext);
    await settle(tester);
    await gesture.cancel();
    await settle(tester);
    expect(h.queue, h.songIds);
    expect(
      find.descendant(of: find.byType(QueueRow), matching: find.text('Blue Static')),
      findsNothing,
      reason: 'it plays now',
    );
  });

  testWidgets('Play next on another copy of the song that plays shows a message', (tester) async {
    await show(tester, (h) => [h.songIds[0], h.songIds[1], h.songIds[0], h.songIds[2]]);
    final row = find.ancestor(of: find.text('Paper Lanterns'), matching: find.byType(QueueRow));
    await tester.tap(find.descendant(of: row, matching: find.byTooltip('More for Paper Lanterns')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play next'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('This song is playing now'), findsOneWidget);
  });
}
