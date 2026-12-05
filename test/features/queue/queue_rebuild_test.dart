import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/queue/queue_page.dart';

import '../../core/ui_test_kit.dart';
import 'queue_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);
  // The player sends its state every 500 ms while playing; with 600 songs in the queue, a
  // position-only update must not rebuild the list (TODO: Queue page used 32–49% CPU).
  testWidgets('position updates rebuild nothing on the Queue page', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final h = (await tester.runAsync(() async {
      final h = await startQueueHarness(songCount: 600);
      await h.controller.playSongs(h.songIds, listName: 'Big list');
      await h.player.pause();
      return h;
    }))!;
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: themedApp(const QueuePage()),
      ),
    );
    await settle(tester);
    final rebuilt = <String>[];
    debugOnRebuildDirtyWidget = (element, _) =>
        rebuilt.add(element.widget.runtimeType.toString());
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    for (var i = 1; i <= 4; i++) {
      await tester.runAsync(() => h.player.seekTo(i * 500));
      await tester.pump();
    }
    debugOnRebuildDirtyWidget = null;
    expect(rebuilt, isEmpty);
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }
}
