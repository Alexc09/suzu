import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/scenes/calm_scene.dart';
import 'package:music_player/features/desk/scenes/computer_scene.dart';

import 'desk_test_kit.dart';

void main() {
  testWidgets('the sound is measured only while the moving scene can be seen', (tester) async {
    final kit = DeskKit(tester);
    await kit.open(isPlaying: true, scenes: [computerScene, calmScene]);
    expect(kit.levels.isWatched, isTrue);

    await kit.player.pause();
    await kit.settle();
    expect(kit.levels.isWatched, isFalse);
    await kit.player.play();
    await kit.settle();
    expect(kit.levels.isWatched, isTrue);

    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    // No pump: in the background there are no frames.
    expect(kit.levels.isWatched, isFalse);
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await kit.settle();
    expect(kit.levels.isWatched, isTrue);

    // The sheet covers the scene, and its small pictures measure nothing.
    await kit.tapScene();
    await kit.tapScene();
    await kit.openSheet();
    expect(kit.isSheetOpen, isTrue);
    expect(kit.levels.isWatched, isFalse);
    kit.navigator.currentState!.pop();
    await kit.settle();
    expect(kit.levels.isWatched, isTrue);

    await kit.swipe(const Offset(-200, 0));
    expect(kit.levels.isWatched, isFalse, reason: 'another scene');
    await kit.swipe(const Offset(-200, 0));
    expect(kit.levels.isWatched, isTrue);

    kit.navigator.currentState!.pop();
    await kit.settle();
    expect(kit.isPageOpen, isFalse);
    expect(kit.levels.isWatched, isFalse);
    await kit.close();
  });

  testWidgets('with animations removed nothing is measured', (tester) async {
    final kit = DeskKit(tester);
    await kit.open(isPlaying: true, disableAnimations: true, scenes: [computerScene]);
    expect(kit.levels.isWatched, isFalse);
    await kit.close();
  });
}
