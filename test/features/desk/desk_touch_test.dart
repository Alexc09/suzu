import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_focus.dart';
import 'package:music_player/features/desk/desk_movement.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/desk_touch.dart';
import 'package:music_player/features/desk/desk_track.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

const _keyRect = Rect.fromLTWH(100, 100, 20, 20);
const _lineRect = Rect.fromLTWH(100, 300, 200, 4);
const _armPivot = Offset(200, 500);
const _armTurn = 0.5;

/// A small key, a line and an arm that hangs down from its pivot and turns to the left.
final _partsScene = DeskScene(
  id: 'parts',
  name: (_) => 'Parts',
  backdrop: (_) => const BoxDecoration(color: Colors.black),
  build: (context, data) => Stack(
    children: [
      Positioned.fromRect(
        rect: _keyRect,
        child: DeskKey(
          label: 'Stop',
          onPressed: data.actions.playPause,
          builder: (_, isPressed) => ColoredBox(color: isPressed ? Colors.red : Colors.blue),
        ),
      ),
      Positioned.fromRect(
        rect: _lineRect,
        child: DeskDragArea(data: data, isSpoken: true, child: const Text('line')),
      ),
      Positioned(
        left: _armPivot.dx - 30,
        top: _armPivot.dy,
        width: 60,
        height: 200,
        child: DeskGlide(
          data: data,
          valueOf: (data) => data.progress.value.share * _armTurn,
          builder: (_, turn) => AnimatedBuilder(
            animation: turn,
            builder: (_, arm) =>
                Transform.rotate(angle: turn.value, alignment: Alignment.topCenter, child: arm),
            child: DeskDragArea(
              data: data,
              isSpoken: false,
              isGrabbed: true,
              track: const DeskArcTrack(
                pivot: Offset(30, 0),
                startAngle: math.pi / 2,
                endAngle: math.pi / 2 + _armTurn,
              ),
              child: const ColoredBox(key: Key('arm'), color: Colors.grey),
            ),
          ),
        ),
      ),
    ],
  ),
);

void main() {
  late DeskTestSong song;
  late DeskActionLog log;

  setUp(() {
    song = DeskTestSong();
    song.progress.value = const DeskProgress(Duration(seconds: 50), Duration(seconds: 200));
    log = DeskActionLog();
  });

  // Twice the canvas, so that places on screen and on the canvas differ.
  Future<void> show(WidgetTester tester, {bool isSmallPicture = false}) async {
    usePhoneWindow(tester, size: const Size(824, 1830));
    await tester.pumpWidget(
      deskApp(
        _partsScene,
        song.data(actions: log.actions, isPlaying: false),
        isSmallPicture: isSmallPicture,
      ),
    );
  }

  Color keyColor(WidgetTester tester) => tester
      .widget<ColoredBox>(
        find.descendant(of: find.byType(DeskKey), matching: find.byType(ColoredBox)),
      )
      .color;

  group('a key', () {
    testWidgets('takes touches on 48 x 48 of the canvas and no more', (tester) async {
      await show(tester);
      final center = _keyRect.center;
      await tester.tapAt((center + const Offset(23, -23)) * 2);
      expect(log.calls, ['playPause']);
      await tester.tapAt((center + const Offset(25, 0)) * 2);
      expect(log.calls, hasLength(1));
      await tester.pump(DeskKey.shortestPress);
    });

    testWidgets('shows the press at once, and a quick tap for 90 ms', (tester) async {
      await show(tester);
      final finger = await tester.startGesture(_keyRect.center * 2);
      await tester.pump();
      expect(keyColor(tester), Colors.red);
      await finger.up();
      await tester.pump(const Duration(milliseconds: 80));
      expect(keyColor(tester), Colors.red);
      await tester.pump(const Duration(milliseconds: 10));
      expect(keyColor(tester), Colors.blue);

      final longPress = await tester.startGesture(_keyRect.center * 2);
      await tester.pump(const Duration(seconds: 1));
      expect(keyColor(tester), Colors.red);
      await longPress.up();
      await tester.pump();
      expect(keyColor(tester), Colors.blue);
      expect(log.calls, ['playPause', 'playPause']);
    });

    testWidgets('comes up again when the finger moves away', (tester) async {
      await show(tester);
      final finger = await tester.startGesture(_keyRect.center * 2);
      await tester.pump(DeskKey.shortestPress);
      await finger.moveBy(const Offset(30, 0));
      await tester.pump();
      expect(keyColor(tester), Colors.blue);
      await finger.up();
      expect(log.calls, isEmpty);
    });

    testWidgets('can go while it is pressed', (tester) async {
      await show(tester);
      final finger = await tester.startGesture(_keyRect.center * 2);
      await tester.pumpWidget(const SizedBox());
      await finger.up();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('is felt when it acts', (tester) async {
      final felt = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
        call,
      ) async {
        if (call.method == 'HapticFeedback.vibrate') felt.add(call.arguments);
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await show(tester);
      await tester.tapAt(_keyRect.center * 2);
      expect(felt, ['HapticFeedbackType.selectionClick']);
      await tester.pump(DeskKey.shortestPress);
    });

    testWidgets('is a button for the screen reader, as large as its touch area', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(tester);
      final node = find.semantics.byLabel('Stop').evaluate().single;
      expect(node, isSemantics(label: 'Stop', isButton: true, hasTapAction: true));
      expect(node.rect.size, const Size(48, 48));
      tester.semantics.tap(find.semantics.byLabel('Stop'));
      expect(log.calls, ['playPause']);
      semantics.dispose();
    });
  });

  group('a line', () {
    testWidgets('jumps to a tap, also a little above it', (tester) async {
      await show(tester);
      await tester.tapAt(const Offset(150, 282) * 2);
      expect(log.calls, ['jump 0.25']);
    });

    testWidgets('follows the finger from where it came down, not beyond its ends', (tester) async {
      await show(tester);
      final finger = await tester.startGesture(const Offset(200, 302) * 2);
      await finger.moveBy(const Offset(40, 0));
      await finger.moveBy(const Offset(400, 90));
      await finger.up();
      expect(log.calls, ['begin 0.50', 'move 0.60', 'move 1.00', 'end']);
    });

    testWidgets('does not jump when the phone takes the finger away', (tester) async {
      await show(tester);
      final finger = await tester.startGesture(const Offset(200, 302) * 2);
      await finger.moveBy(const Offset(40, 0));
      await finger.cancel();
      expect(log.calls, ['begin 0.50', 'move 0.60', 'cancel']);
    });

    testWidgets('gives the drag up when the scene goes', (tester) async {
      await show(tester);
      final finger = await tester.startGesture(const Offset(200, 302) * 2);
      await finger.moveBy(const Offset(40, 0));
      await tester.pumpWidget(const SizedBox());
      await finger.up();
      expect(log.calls, ['begin 0.50', 'move 0.60', 'cancel']);
    });

    testWidgets('is the only slider for the screen reader, and follows the song', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(tester);
      final slider = find.semantics.byLabel('Position in song');
      expect(slider, findsOne);
      expect(find.semantics.byLabel('line'), findsNothing);
      Matcher at(String value, String more, String less) => isSemantics(
        isSlider: true,
        value: value,
        increasedValue: more,
        decreasedValue: less,
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      );
      expect(slider.evaluate().single, at('0:50 of 3:20', '1:00 of 3:20', '0:40 of 3:20'));
      tester.semantics.increase(slider);
      tester.semantics.decrease(slider);
      expect(log.calls, ['jump 0.30', 'jump 0.20']);

      song.progress.value = const DeskProgress(Duration(seconds: 199), Duration(seconds: 200));
      await tester.pump();
      expect(slider.evaluate().single, at('3:19 of 3:20', '3:20 of 3:20', '3:09 of 3:20'));

      song.progress.value = const DeskProgress(Duration(seconds: 7), Duration.zero);
      await tester.pump();
      expect(
        slider.evaluate().single,
        isSemantics(value: '0:07', hasIncreaseAction: false, isEnabled: false),
      );
      semantics.dispose();
    });
  });

  group('an arm', () {
    /// On the canvas, for a place on the arm [along] from its pivot.
    Offset onArm(double share, [double along = 150]) =>
        _armPivot + Offset.fromDirection(math.pi / 2 + share * _armTurn, along);

    testWidgets('moves as far as the finger, wherever it is grabbed', (tester) async {
      await show(tester);
      // Not in its middle: the arm must not jump under the finger.
      final start = onArm(0.35);
      final finger = await tester.startGesture(start * 2);
      await finger.moveTo(onArm(0.65) * 2);
      expect(log.calls, ['begin 0.25', 'move 0.55']);
      await finger.moveTo(onArm(-0.4) * 2);
      expect(log.calls.last, 'move 0.00');
      await finger.up();
      expect(log.calls.last, 'end');
    });

    testWidgets('does nothing on a tap', (tester) async {
      await show(tester);
      await tester.tapAt(onArm(0.25) * 2);
      expect(log.calls, isEmpty);
    });

    testWidgets('is with the finger at once, and glides after a jump', (tester) async {
      await show(tester);
      double turn() => tester
          .widget<Transform>(
            find.ancestor(of: find.byKey(const Key('arm')), matching: find.byType(Transform)).first,
          )
          .transform
          .getRotation()
          .entry(1, 0);
      expect(turn(), closeTo(math.sin(0.25 * _armTurn), 1e-6));
      const length = Duration(seconds: 200);
      for (final share in [0.8, 0.1]) {
        song.progress.value = DeskProgress(length * share, length, isHeld: true);
        await tester.pump();
        expect(turn(), closeTo(math.sin(share * _armTurn), 1e-6));
      }
      song.progress.value = DeskProgress(length * 0.1, length);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      song.progress.value = DeskProgress(length * 0.9, length);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(turn(), closeTo(math.sin(0.5 * _armTurn), 1e-3));
      await tester.pumpAndSettle();
    });
  });

  group('with a keyboard', () {
    bool hasRing(WidgetTester tester, Type part) => tester
        .widgetList<CustomPaint>(
          find.descendant(of: find.byType(part), matching: find.byType(CustomPaint)),
        )
        .any((paint) => paint.foregroundPainter is DeskFocusRingPainter);

    setUp(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional);
    tearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);

    testWidgets('Tab reaches a key, which gets a ring; Enter and Space press it once', (
      tester,
    ) async {
      await show(tester);
      expect(hasRing(tester, DeskKey), isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(hasRing(tester, DeskKey), isTrue);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(keyColor(tester), Colors.red);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      expect(log.calls, ['playPause']);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(log.calls, ['playPause', 'playPause']);
      await tester.pump(DeskKey.shortestPress);
      expect(keyColor(tester), Colors.blue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(log.calls, hasLength(2), reason: 'a key leaves the arrows to the page');
    });

    testWidgets('the arrows move the song by 5 seconds at the slider, not at the arm', (
      tester,
    ) async {
      await show(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(hasRing(tester, DeskDragArea), isTrue);
      expect(await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight), isTrue);
      expect(await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft), isTrue);
      expect(log.calls, ['jump 0.28', 'jump 0.23']);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(hasRing(tester, DeskKey), isTrue, reason: 'the silent arm is passed by');
    });
  });

  testWidgets('nothing in a small picture can be touched', (tester) async {
    await show(tester, isSmallPicture: true);
    await tester.tapAt(_keyRect.center * 2);
    await tester.tapAt(_lineRect.center * 2);
    await tester.dragFrom(_lineRect.center * 2, const Offset(60, 0));
    expect(log.calls, isEmpty);
  });
}
