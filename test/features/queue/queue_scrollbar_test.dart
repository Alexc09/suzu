import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/features/queue/queue_page.dart';
import 'package:music_player/features/queue/queue_row.dart';
import 'package:music_player/features/queue/queue_view_model.dart';

import '../../core/ui_test_kit.dart';
import '../../core/widgets/scrollbar_kit.dart';
import '../player_bar/player_test_kit.dart';
import 'queue_test_kit.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
  }
}

/// The Queue shows all songs of a list that the user added with Play next, however many.
void main() {
  setUpAll(loadAppFonts);

  const addedCount = 600;
  final list = find.byType(CustomScrollView);

  Future<PlayerHarness> show(WidgetTester tester) async {
    usePhoneWindow(tester);
    final h = (await tester.runAsync(() async {
      final h = await startQueueHarness(songCount: addedCount + 1);
      await h.controller.playSongs(h.songIds.take(1).toList(), listName: 'Rainy Day Mix');
      await h.host.playAllNext(h.songIds.skip(1).toList());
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

  testWidgets('one drag of the thumb goes to the last song and builds few rows', (tester) async {
    await show(tester);
    await tester.showThumb(list);
    final finger = await tester.takeThumb();
    var rows = 0;
    debugOnRebuildDirtyWidget = (element, _) => rows += element.widget is QueueRow ? 1 : 0;
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    await tester.moveThumb(finger, 100, steps: 1);
    // In one frame, over more than 70 songs.
    expect(rows, lessThan(40));
    await tester.moveThumb(finger, 800, steps: 40);
    debugOnRebuildDirtyWidget = null;
    await finger.up();
    await settle(tester);
    expect(find.text('Made-up Song ${addedCount + 1}'), findsOneWidget);
    expect(rows, lessThan(addedCount));
  });

  /// Puts the handle of a row under the thumb and returns its middle.
  Future<(QueueEntry song, Offset handle)> handleUnderThumb(WidgetTester tester) async {
    tester.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(600);
    await tester.showThumb(list);
    final entry = tester.widget<QueueRow>(find.byType(QueueRow).at(4)).entry;
    final row = find.ancestor(of: find.text(entry.song.title), matching: find.byType(QueueRow));
    Offset handle() =>
        tester.getCenter(find.descendant(of: row, matching: find.byIcon(AppIcons.dragIndicator)));
    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(position.pixels + handle().dy - tester.thumb!.center.dy);
    await tester.pump();
    expect(handle().dy, closeTo(tester.thumb!.center.dy, 5));
    return (entry, handle());
  }

  testWidgets('a handle under the thumb moves its song', (tester) async {
    final h = await show(tester);
    final (entry, handle) = await handleUnderThumb(tester);
    final before = [...h.queue];
    final finger = await tester.startGesture(handle);
    // Longer than the thumb needs to be taken.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.moveThumb(finger, 100, steps: 10);
    await tester.pump(const Duration(milliseconds: 300));
    await finger.up();
    await settle(tester);
    expect(before[entry.queueIndex], entry.song.id);
    expect(h.queue.indexOf(entry.song.id), greaterThan(entry.queueIndex));
    expect(find.text(entry.song.title), findsOneWidget, reason: 'the list did not run away');
  });

  testWidgets('beside the handle, at the very edge, the finger takes the thumb', (tester) async {
    final h = await show(tester);
    final before = [...h.queue];
    final (entry, handle) = await handleUnderThumb(tester);
    final finger = await tester.startGesture(Offset(phoneSize.width - 8, handle.dy));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.moveThumb(finger, 300);
    await finger.up();
    await settle(tester);
    expect(h.queue, before);
    expect(find.text(entry.song.title), findsNothing);
  });
}
