import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_night.dart';
import 'package:music_player/features/desk/desk_page.dart';
import 'package:music_player/features/desk/desk_parts.dart';
import 'package:music_player/features/desk/desk_progress_bar.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/desk_stage.dart';
import 'package:music_player/features/desk/desk_touch.dart';
import 'package:music_player/features/desk/scenes/calm_scene.dart';
import 'package:music_player/features/desk/scenes/neon_scene.dart';

import '../../core/ui_test_kit.dart';
import 'desk_test_kit.dart';

/// Has all its keys itself.
final _ownKeysScene = DeskScene(
  id: 'keys',
  name: (_) => 'Keys',
  backdrop: (_) => const BoxDecoration(color: Colors.black),
  hasOwnControls: true,
  build: (_, data) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (final (label, action) in [
        ('Previous', data.actions.previous),
        (data.isPlaying ? 'Pause' : 'Play', data.actions.playPause),
        ('Next', data.actions.next),
        ('Eject', data.actions.openScenes),
        ('Off', data.actions.close),
      ])
        DeskKey(
          label: label,
          onPressed: action,
          builder: (_, _) => SizedBox(key: Key(label), width: 60, height: 60),
        ),
    ],
  ),
);

/// By its label or its tooltip, as the glass buttons have.
SemanticsFinder _spoken(String words) =>
    find.semantics.byPredicate((node) => node.label == words || node.tooltip == words);

void main() {
  setUpAll(loadAppFonts);

  Finder onPage(Type part) =>
      find.descendant(of: find.byType(DeskPage), matching: find.byType(part));
  DeskProgress shown(WidgetTester tester) =>
      tester.widget<DeskStage>(onPage(DeskStage)).data.progress.value;
  String sceneId(WidgetTester tester) => tester.widget<DeskStage>(onPage(DeskStage)).scene.id;

  const looks = [calmScene, neonScene];
  for (final scene in looks) {
    for (final size in const [Size(412, 915), Size(915, 412), Size(320, 600), Size(1000, 1400)]) {
      testWidgets(
        '${scene.id} at $size: the cover plays, the line jumps, the buttons stay as they are',
        (tester) async {
          var time = DateTime(2026, 3, 1, 15);
          while (deskDriftAt(time) == Offset.zero) {
            time = time.add(const Duration(minutes: 1));
          }
          final kit = DeskKit(tester, time: time);
          await kit.open(size: size, scenes: [scene, ...looks.where((other) => other != scene)]);
          expect(tester.widget<DeskStage>(onPage(DeskStage)).drift, isNot(Offset.zero));
          final lengthMs = kit.player.state.durationMs;
          expect(lengthMs, greaterThan(20000));
          final line = tester.getRect(onPage(DeskProgressBar));
          Offset onLine(double share) => line.centerLeft + Offset(line.width * share, 0);

          for (final areShown in [true, false]) {
            if (kit.areButtonsShown != areShown) await tester.pump(const Duration(seconds: 5));
            await kit.settle();
            expect(kit.areButtonsShown, areShown);
            final wasPlaying = kit.player.state.isPlaying;
            await tester.tapAt(tester.getTopLeft(onPage(DeskCover)) + const Offset(20, 60));
            await tester.pump(DeskKey.shortestPress);
            expect(kit.player.state.isPlaying, !wasPlaying);
            expect(kit.areButtonsShown, areShown);

            await tester.tapAt(onLine(0.5));
            await tester.pump();
            expect(kit.player.state.positionMs, closeTo(lengthMs * 0.5, lengthMs * 0.01));
            expect(kit.areButtonsShown, areShown);

            final before = kit.player.state.positionMs;
            final finger = await tester.startGesture(onLine(0.25));
            await finger.moveTo(onLine(0.8));
            await tester.pump();
            expect(shown(tester).share, closeTo(0.8, 0.01));
            expect(kit.player.state.positionMs, before);
            await finger.up();
            await tester.pump();
            expect(kit.player.state.positionMs, closeTo(lengthMs * 0.8, lengthMs * 0.01));
            expect(sceneId(tester), scene.id);
            expect(kit.areButtonsShown, areShown);
          }

          await tester.tapAt(tester.getTopLeft(find.byType(DeskPage)) + const Offset(3, 200));
          await tester.pump();
          expect(kit.areButtonsShown, isTrue, reason: 'a tap elsewhere still shows them');
          await kit.player.pause();
          await kit.close();
        },
      );
    }
  }

  testWidgets('a swipe that starts on the cover changes the scene and does not play', (
    tester,
  ) async {
    final kit = DeskKit(tester);
    await kit.open(scenes: looks);
    await tester.dragFrom(tester.getCenter(onPage(DeskCover)), const Offset(-150, 0));
    await kit.settle();
    expect(sceneId(tester), neonScene.id);
    expect(kit.player.state.isPlaying, isFalse);
    await kit.close();
  });

  testWidgets('another scene in the middle of a drag gives the drag up', (tester) async {
    final kit = DeskKit(tester);
    await kit.open(scenes: looks);
    final line = tester.getRect(onPage(DeskProgressBar));
    final finger = await tester.startGesture(line.center);
    await finger.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(shown(tester).isHeld, isTrue);
    await tester.dragFrom(tester.getCenter(onPage(DeskCover)), const Offset(-150, 0));
    await kit.settle();
    expect(sceneId(tester), neonScene.id);
    expect(shown(tester), DeskProgress(Duration.zero, shown(tester).length));
    await finger.up();
    await kit.settle();
    expect(kit.player.state.positionMs, 0);
    await kit.close();
  });

  testWidgets('another song in the middle of a drag gives the drag up', (tester) async {
    final kit = DeskKit(tester);
    await kit.open(scenes: looks);
    final line = tester.getRect(onPage(DeskProgressBar));
    final finger = await tester.startGesture(line.center);
    await finger.moveBy(const Offset(60, 0));
    await kit.player.skipToNext();
    await kit.settle();
    await finger.moveBy(const Offset(10, 0));
    await finger.up();
    await kit.settle();
    expect(kit.player.state.currentSongId, kit.ids[1]);
    expect(kit.player.state.positionMs, 0);
    expect(shown(tester).position, Duration.zero);
    await kit.close();
  });

  testWidgets('the screen reader gets each thing of a scene once', (tester) async {
    final semantics = tester.ensureSemantics();
    final kit = DeskKit(tester);
    await kit.open(hasScreenReader: true, scenes: looks);
    for (final label in ['Play', 'Previous', 'Next', 'Position in song']) {
      expect(_spoken(label), findsOne, reason: label);
    }
    expect(find.semantics.byLabel(RegExp(r'^\d+:\d\d / ')), findsNothing);
    tester.semantics.increase(find.semantics.byLabel('Position in song'));
    await tester.pump();
    expect(shown(tester).share, closeTo(0.05, 0.01));
    await expectAccessibleTapTargets(tester);
    semantics.dispose();
    await kit.close();
  });

  testWidgets('a scene with its own keys has no second ones, and the top row stays', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final kit = DeskKit(tester);
    await kit.open(hasScreenReader: true, scenes: [_ownKeysScene, calmScene]);
    for (final label in [
      ...['Previous', 'Play', 'Next', 'Eject', 'Off'],
      ...['Close Suzu on your desk', 'Night: dark and dim', 'Choose a scene'],
    ]) {
      expect(_spoken(label), findsOne, reason: label);
    }
    tester.semantics.tap(find.semantics.byLabel('Play'));
    await kit.settle();
    expect(kit.player.state.isPlaying, isTrue);
    expect(find.semantics.byLabel('Pause'), findsOne);
    await tester.tap(find.byKey(const Key('Next')));
    await kit.settle();
    expect(kit.player.state.currentSongId, kit.ids[1]);
    await tester.tap(find.byKey(const Key('Previous')));
    await kit.settle();
    expect(kit.player.state.currentSongId, kit.ids[0]);
    await kit.player.pause();
    await tester.tap(find.byKey(const Key('Eject')));
    await kit.settle();
    expect(kit.isSheetOpen, isTrue);
    await tester.tapAt(const Offset(200, 40));
    await kit.settle();
    await tester.tap(find.byKey(const Key('Off')));
    await kit.settle();
    expect(kit.isPageOpen, isFalse);
    semantics.dispose();
    await kit.close();
  });
}
