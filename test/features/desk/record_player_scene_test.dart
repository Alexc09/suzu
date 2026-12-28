import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_movement.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/desk_touch.dart';
import 'package:music_player/features/desk/scenes/record_player_scene.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

double _armDegrees(WidgetTester tester) => 360 * _turning(tester, isArm: true).share.value;

DeskTurning _turning(WidgetTester tester, {required bool isArm}) => tester
    .widgetList<DeskTurning>(find.byType(DeskTurning))
    .singleWhere((part) => (part.pivot != null) == isArm);

void main() {
  setUpAll(loadAppFonts);

  double degreesAt(double share) => 13 + 17 * share;

  testWidgets('the arm follows the song, glides over a jump and lies beside when paused', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    void go(int seconds) => song.progress.value = DeskProgress(
      Duration(seconds: seconds),
      const Duration(seconds: 200),
    );
    go(100);
    await tester.pumpWidget(deskApp(recordPlayerScene, song.data()));
    expect(_armDegrees(tester), closeTo(degreesAt(0.5), 0.01));

    go(101);
    await tester.pump();
    expect(_armDegrees(tester), closeTo(degreesAt(0.505), 0.01));

    go(200);
    await tester.pump();
    expect(_armDegrees(tester), lessThan(degreesAt(0.6)));
    await pumpFrames(tester, const Duration(milliseconds: 1300));
    expect(_armDegrees(tester), closeTo(degreesAt(1), 0.01));

    await tester.pumpWidget(deskApp(recordPlayerScene, song.data(isPlaying: false)));
    await pumpFrames(tester, const Duration(milliseconds: 300));
    expect(_armDegrees(tester), inExclusiveRange(0, 29));
    await pumpFrames(tester, const Duration(seconds: 1));
    expect(_armDegrees(tester), 0);
  });

  testWidgets('with animations removed the arm jumps', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    Widget app({required bool isPlaying}) => deskApp(
      recordPlayerScene,
      song.data(isPlaying: isPlaying, isMoving: false),
      disableAnimations: true,
    );
    await tester.pumpWidget(app(isPlaying: true));
    expect(_armDegrees(tester), greaterThan(13));
    await tester.pumpWidget(app(isPlaying: false));
    await tester.pump();
    expect(_armDegrees(tester), 0);
  });

  testWidgets('one second paints the turning label 30 times and the rest never', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    await tester.pumpWidget(deskApp(recordPlayerScene, song.data()));
    await tester.pump();
    const second = Duration(seconds: 1);
    final before = _turning(tester, isArm: false).share.value;
    expect(await countPaints<RenderObject>(tester, second), inInclusiveRange(29, 31));
    final turned = (_turning(tester, isArm: false).share.value - before) % 1;
    expect(turned, closeTo(1 / 1.8, 0.02), reason: 'a turn takes 1.8 seconds');

    song.progress.value = const DeskProgress(Duration(minutes: 2), songLength);
    expect(await countPaints<RenderParagraph>(tester, second), 1, reason: 'only the time');
    await tester.pumpWidget(const SizedBox());
  });

  // On the canvas, from tonal-desk.css.
  const layouts = [
    (
      name: 'upright',
      isUpright: true,
      window: Size(412, 915),
      record: Offset(120, 281),
      corner: Offset(58, 154),
      keys: [Offset(87, 476), Offset(206, 476), Offset(325, 476)],
      armPivot: Offset(337.6, 160.2),
    ),
    (
      name: 'sideways',
      isUpright: false,
      window: Size(915, 412),
      record: Offset(140, 172),
      corner: Offset(85, 61),
      keys: [Offset(110, 342), Offset(214, 342), Offset(318, 342)],
      armPivot: Offset(328.8, 66.8),
    ),
  ];
  for (final layout in layouts) {
    late DeskTestSong song;
    late DeskActionLog log;

    Future<void> show(WidgetTester tester, {required bool isPlaying}) async {
      usePhoneWindow(tester, size: layout.window);
      song = DeskTestSong();
      song.progress.value = const DeskProgress(Duration(seconds: 50), Duration(seconds: 200));
      log = DeskActionLog();
      await tester.pumpWidget(
        deskApp(
          recordPlayerScene,
          song.data(
            isPlaying: isPlaying,
            isMoving: false,
            isUpright: layout.isUpright,
            actions: log.actions,
          ),
        ),
      );
    }

    /// On the arm while it is turned by [degrees].
    Offset onArm(double degrees, [double along = 150]) =>
        layout.armPivot + Offset.fromDirection((90 + degrees) * math.pi / 180, along);

    testWidgets('${layout.name}: the three keys and a tap on the round record', (tester) async {
      for (final isPlaying in [true, false]) {
        await show(tester, isPlaying: isPlaying);
        for (final key in layout.keys) {
          await tester.tapAt(key);
        }
        expect(log.calls, ['previous', 'playPause', 'next']);
        await tester.tapAt(layout.record);
        expect(log.calls, hasLength(4));
        expect(log.calls.last, 'playPause');
        await tester.tapAt(layout.corner);
        expect(log.calls, hasLength(4), reason: 'beside the record');
        await tester.pump(DeskKey.shortestPress);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('${layout.name}: the arm drags over the whole song, 13 to 30 degrees', (
      tester,
    ) async {
      await show(tester, isPlaying: true);
      final finger = await tester.startGesture(onArm(degreesAt(0.25)));
      await finger.moveTo(onArm(degreesAt(0.75)));
      expect(log.calls, ['begin 0.25', 'move 0.75']);
      await finger.moveTo(onArm(45));
      expect(log.calls.last, 'move 1.00');
      await finger.moveTo(onArm(0));
      expect(log.calls.last, 'move 0.00');
      await finger.up();
      expect(log.calls.last, 'end');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('${layout.name}: it can be grabbed 20 beside the arm', (tester) async {
      await show(tester, isPlaying: true);
      // 45 of the 50 upright; the reach stays 20 when the arm is smaller.
      final beside = Offset.fromDirection(degreesAt(0.25) * math.pi / 180, 44);
      await tester.dragFrom(onArm(degreesAt(0.25), 100) + beside, const Offset(-20, 0));
      expect(log.calls.first, 'begin 0.25');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('${layout.name}: grabbed while paused, the arm lies over the record; let go, it '
        'goes back beside it', (tester) async {
      await show(tester, isPlaying: false);
      expect(_armDegrees(tester), 0);
      final finger = await tester.startGesture(onArm(0));
      await finger.moveTo(onArm(8.5));
      expect(log.calls, ['begin 0.25', 'move 0.75']);
      const length = Duration(seconds: 200);
      song.progress.value = DeskProgress(length * 0.75, length, isHeld: true);
      await tester.pump();
      expect(_armDegrees(tester), closeTo(degreesAt(0.75), 0.01));
      await finger.up();
      expect(log.calls.last, 'end');
      song.progress.value = DeskProgress(length * 0.75, length);
      await tester.pump();
      await pumpFrames(tester, const Duration(milliseconds: 200));
      expect(_armDegrees(tester), inExclusiveRange(0, degreesAt(0.75)));
      await pumpFrames(tester, const Duration(milliseconds: 1200));
      expect(_armDegrees(tester), 0);
      expect(log.calls, isNot(contains('playPause')), reason: 'the song stays paused');
    });

    testWidgets('${layout.name}: a tap on the arm plays or pauses, as on the record below it', (
      tester,
    ) async {
      await show(tester, isPlaying: true);
      await tester.tapAt(onArm(degreesAt(0.25)));
      expect(log.calls, ['playPause']);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('the screen reader gets each key and the place in the song once', (tester) async {
    final semantics = tester.ensureSemantics();
    usePhoneWindow(tester);
    await tester.pumpWidget(deskApp(recordPlayerScene, DeskTestSong().data(isMoving: false)));
    for (final label in ['Previous', 'Pause', 'Next', 'Position in song']) {
      expect(find.semantics.byLabel(label), findsOne, reason: label);
    }
    expect(find.semantics.byLabel(RegExp('START|Play|/ ')), findsNothing);
    semantics.dispose();
  });
}
