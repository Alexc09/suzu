import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/queue/queue_page.dart';
import 'package:music_player/platform/fake_player_service.dart';

import '../../core/ui_test_kit.dart';
import 'queue_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);
  // The player sends its state every 500 ms while playing; with 600 songs in the queue, a
  // position-only update must not rebuild the list (TODO: Queue page used 32–49% CPU).
  testWidgets('position updates rebuild nothing on the Queue page', (tester) async {
    usePhoneWindow(tester);
    final h = (await tester.runAsync(() async {
      final h = await startQueueHarness(songCount: 600);
      await h.controller.playSongs(h.songIds, listName: 'Big list');
      await h.player.pause();
      return h;
    }))!;
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      UncontrolledProviderScope(container: h.container, child: themedApp(const QueuePage())),
    );
    await settle(tester);
    final rebuilt = <String>[];
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget.runtimeType.toString());
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    for (var i = 1; i <= 4; i++) {
      await tester.runAsync(() => h.player.seekTo(i * 500));
      await tester.pump();
    }
    debugOnRebuildDirtyWidget = null;
    expect(rebuilt, isEmpty);
  });

  // While music played, the phone's UI and raster threads used about 18% of a core on the Queue
  // page (2026-12-06), against about 0% paused: every frame redraws the whole screen, and the
  // playing bars asked for 30 a second. Counts the frames asked for in 2 s of playing, with the
  // player's 500 ms state events, and the row rebuilds.
  testWidgets('a playing queue asks for at most 12 frames a second and rebuilds no rows', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final h = (await tester.runAsync(() async {
      final h = await startQueueHarness(songCount: 600);
      await h.controller.playSongs(h.songIds, listName: 'Big list');
      return h;
    }))!;
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      UncontrolledProviderScope(container: h.container, child: themedApp(const QueuePage())),
    );
    await settle(tester);
    expect(h.player.state.isPlaying, isTrue);
    final rebuilt = <String>[];
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget.runtimeType.toString());
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    const stepMs = 10;
    const playedMs = 2000;
    var frames = 0;
    for (var elapsedMs = 0; elapsedMs < playedMs; elapsedMs += stepMs) {
      if (elapsedMs % FakePlayerService.tickInterval.inMilliseconds == 0) {
        await tester.runAsync(() async => h.timers.fire());
      }
      // Lets the time pass without drawing, so the frames the page asks for can be counted.
      await tester.binding.delayed(const Duration(milliseconds: stepMs));
      if (tester.binding.hasScheduledFrame) {
        frames++;
        await tester.pump();
      }
    }
    debugOnRebuildDirtyWidget = null;
    expect(rebuilt, isNot(contains('QueueRow')));
    // 24 bar steps in 2 s (was 60), and the state events add none.
    expect(frames, inInclusiveRange(20, 26));
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
  }
}
