import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/features/desk/desk_page.dart';
import 'package:music_player/features/desk/desk_stage.dart';
import 'package:music_player/features/desk/desk_touch.dart';
import 'package:music_player/features/desk/scenes/cassette_scene.dart';
import 'package:music_player/features/desk/scenes/record_player_scene.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';
import 'desk_test_kit.dart';

/// The record player and the cassette deck on the page, with the player behind them.
void main() {
  setUpAll(loadAppFonts);

  DeskStage stage(WidgetTester tester) => tester.widget<DeskStage>(
    find.descendant(of: find.byType(DeskPage), matching: find.byType(DeskStage)),
  );

  const looks = [
    (
      scene: recordPlayerScene,
      play: Offset(206, 476),
      pause: Offset(206, 476),
      next: Offset(325, 476),
    ),
    (scene: cassetteScene, play: Offset(164, 692), pause: Offset(248, 692), next: Offset(332, 692)),
  ];
  for (final look in looks) {
    Future<DeskKit> open(WidgetTester tester) async {
      final kit = DeskKit(tester);
      final other = looks.firstWhere((other) => other != look).scene;
      await kit.open(size: const Size(412, 915), scenes: [look.scene, other]);
      return kit;
    }

    testWidgets('${look.scene.id}: the keys work the player and leave the top row hidden', (
      tester,
    ) async {
      final kit = await open(tester);
      await tester.pump(const Duration(seconds: 5));
      await kit.settle();
      expect(kit.areButtonsShown, isFalse);
      await tester.tapAt(look.play);
      await kit.settle();
      expect(kit.player.state.isPlaying, isTrue);
      await tester.tapAt(look.pause);
      await kit.settle();
      expect(kit.player.state.isPlaying, isFalse);
      await tester.tapAt(look.next);
      await kit.settle();
      expect(kit.player.state.currentSongId, kit.ids[1]);
      expect(kit.areButtonsShown, isFalse);
      await kit.close();
    });

    testWidgets('${look.scene.id}: a swipe from a key changes the scene and does not press it', (
      tester,
    ) async {
      final kit = await open(tester);
      await tester.dragFrom(look.next, const Offset(-150, 0));
      await kit.settle();
      expect(stage(tester).scene.id, isNot(look.scene.id));
      expect(kit.player.state.currentSongId, kit.ids[0]);
      await kit.close();
    });
  }

  testWidgets('a held key winds; sliding away from it neither skips nor changes the scene', (
    tester,
  ) async {
    final kit = DeskKit(tester);
    await kit.open(size: const Size(412, 915), scenes: [cassetteScene, recordPlayerScene]);
    final finger = await tester.startGesture(const Offset(332, 692));
    await tester.pump(DeskKey.holdDelay);
    await pumpFrames(tester, const Duration(seconds: 1));
    expect(kit.player.state.positionMs, 0);
    final reached = stage(tester).data.progress.value.position;
    expect(reached, greaterThan(const Duration(seconds: 6)));
    await finger.moveBy(const Offset(-200, 0));
    await finger.up();
    await kit.settle();
    expect(kit.player.state.positionMs, closeTo(reached.inMilliseconds, 2));
    expect(kit.player.state.currentSongId, kit.ids[0]);
    expect(stage(tester).scene.id, cassetteScene.id);
    await kit.close();
  });

  testWidgets('a key reached with Tab is pressed by Enter; the arrows change the scene there', (
    tester,
  ) async {
    final kit = DeskKit(tester);
    await kit.open(size: const Size(412, 915), scenes: [cassetteScene, recordPlayerScene]);
    final next = find.descendant(
      of: find.byType(DeskPage),
      matching: find.byIcon(AppIcons.fastForward),
    );
    Focus.of(tester.element(next)).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await kit.settle();
    expect(kit.player.state.currentSongId, kit.ids[1]);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await kit.settle();
    expect(stage(tester).scene.id, recordPlayerScene.id);
    await kit.close();
  });
}
