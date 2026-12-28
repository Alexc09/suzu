import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/desk_touch.dart';
import 'package:music_player/features/desk/scenes/radio_controls.dart';
import 'package:music_player/features/desk/scenes/radio_scene.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the needle goes along the scale with the song and glides over a jump', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    void go(int seconds) => song.progress.value = DeskProgress(
      Duration(seconds: seconds),
      const Duration(seconds: 200),
    );
    double needle() => painterOf<RadioNeedlePainter>(tester).share.value;

    go(50);
    await tester.pumpWidget(deskApp(radioScene, song.data()));
    expect(needle(), 0.25);
    go(51);
    await tester.pump();
    expect(needle(), 0.255);

    go(151);
    await tester.pump();
    await pumpFrames(tester, const Duration(milliseconds: 500));
    expect(needle(), inExclusiveRange(0.3, 0.7));
    await pumpFrames(tester, const Duration(milliseconds: 700));
    expect(needle(), 0.755);
  });

  testWidgets('the dial gets dark when paused, at once with animations removed', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    double light() => painterOf<RadioNeedlePainter>(tester).light.value;

    await tester.pumpWidget(deskApp(radioScene, song.data()));
    expect(light(), 1);
    await tester.pumpWidget(deskApp(radioScene, song.data(isPlaying: false)));
    await pumpFrames(tester, const Duration(milliseconds: 400));
    expect(light(), inExclusiveRange(0, 1));
    await pumpFrames(tester, const Duration(seconds: 1));
    expect(light(), 0);

    Widget still({required bool isPlaying}) => deskApp(
      radioScene,
      song.data(isPlaying: isPlaying, isMoving: false),
      disableAnimations: true,
    );
    await tester.pumpWidget(still(isPlaying: true));
    expect(light(), 1);
    await tester.pumpWidget(still(isPlaying: false));
    expect(light(), 0);
  });

  testWidgets('playing paints the needle and the Tune knob once a second and nothing else', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    await tester.pumpWidget(deskApp(radioScene, song.data()));
    await tester.pump();
    const second = Duration(seconds: 1);
    expect(await countPaints<RenderObject>(tester, second), 0, reason: 'the song stands still');

    song.progress.value = const DeskProgress(Duration(minutes: 2), songLength);
    expect(await countPaints<RenderObject>(tester, second), 2);
  });

  group('to touch', () {
    late DeskTestSong song;
    late DeskActionLog log;
    setUp(() {
      song = DeskTestSong();
      song.progress.value = const DeskProgress(Duration(seconds: 50), Duration(seconds: 200));
      log = DeskActionLog();
    });

    Future<void> show(
      WidgetTester tester, {
      bool isUpright = true,
      bool isPlaying = true,
      double textScale = 1,
    }) async {
      usePhoneWindow(tester, size: isUpright ? const Size(412, 915) : const Size(915, 412));
      final data = song.data(actions: log.actions, isPlaying: isPlaying, isUpright: isUpright);
      await tester.pumpWidget(deskApp(radioScene, data, textScale: textScale));
    }

    Finder painted<T>() =>
        find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is T);
    Finder keyOf(String label) =>
        find.byWidgetPredicate((widget) => widget is DeskKey && widget.label == label);
    final areas = find.byType(DeskDragArea);
    RadioPointerPainter pointer(WidgetTester tester, Finder part) => tester
        .widgetList<CustomPaint>(find.descendant(of: part, matching: find.byType(CustomPaint)))
        .map((paint) => paint.painter)
        .whereType<RadioPointerPainter>()
        .single;

    testWidgets('the knob plays and pauses, the ivory keys skip', (tester) async {
      for (final isUpright in [true, false]) {
        await show(tester, isUpright: isUpright);
        for (final label in ['Previous', 'Pause', 'Next']) {
          await tester.tap(keyOf(label));
          await tester.pump(DeskKey.shortestPress);
        }
        expect(log.calls, ['previous', 'playPause', 'next']);
        log.calls.clear();
        await show(tester, isUpright: isUpright, isPlaying: false);
        await tester.tap(keyOf('Play'));
        await tester.pump(DeskKey.shortestPress);
        expect(log.calls, ['playPause']);
        log.calls.clear();
      }
    });

    testWidgets('the row fills the front upright and ends at its right side sideways', (
      tester,
    ) async {
      await show(tester);
      expect(tester.getRect(keyOf('Pause')), const Rect.fromLTWH(54, 670, 64, 64));
      expect(tester.getRect(keyOf('Previous')), const Rect.fromLTWH(134, 674, 64, 52));
      expect(tester.getRect(keyOf('Next')), const Rect.fromLTWH(214, 674, 64, 52));
      expect(tester.getRect(areas.last), const Rect.fromLTWH(294, 670, 64, 64));
      await show(tester, isUpright: false);
      expect(tester.getRect(areas.last).right, 851);
      expect(tester.getRect(areas.first), const Rect.fromLTWH(388, 56, 463, 88));
    });

    testWidgets('the first mark of the dial is the start of the song, the last one its end', (
      tester,
    ) async {
      await show(tester);
      final dial = tester.getRect(areas.first);
      await tester.tapAt(dial.centerLeft + const Offset(18, 0));
      await tester.tapAt(dial.center);
      await tester.tapAt(dial.centerRight - const Offset(18, 0));
      await tester.tapAt(dial.centerRight - const Offset(2, 0));
      expect(log.calls, ['jump 0.00', 'jump 0.50', 'jump 1.00', 'jump 1.00']);
    });

    testWidgets('the needle follows a finger on the dial, and is wider from the first touch on', (
      tester,
    ) async {
      await show(tester);
      final needle = painted<RadioNeedlePainter>();
      final dial = tester.getRect(areas.first);
      final finger = await tester.startGesture(dial.center);
      await tester.pump();
      expect(painterOf<RadioNeedlePainter>(tester).isHeld.value, isTrue);
      expect(
        needle,
        paints
          ..rrect()
          ..rrect(rrect: _needleAt(0.25, width: 4)),
      );
      await finger.moveBy(const Offset(26.8, 0));
      await finger.up();
      await tester.pump();
      expect(log.calls, ['begin 0.50', 'move 0.60', 'end']);
      expect(
        needle,
        paints
          ..rrect()
          ..rrect(rrect: _needleAt(0.25, width: 3)),
      );
    });

    testWidgets('the Tune knob goes through the whole song in 260 dp, sideways or upwards', (
      tester,
    ) async {
      await show(tester);
      final knob = tester.getCenter(areas.last);
      await tester.tapAt(knob);
      expect(log.calls, isEmpty, reason: 'a tap turns nothing');
      for (final way in const [Offset(26, 0), Offset(0, -26), Offset(-26, 0), Offset(0, 26)]) {
        final finger = await tester.startGesture(knob + const Offset(9, 9));
        await finger.moveBy(way);
        await finger.up();
      }
      expect(log.calls.where((call) => call != 'end'), [
        for (final share in ['0.35', '0.35', '0.15', '0.15']) ...['begin 0.25', 'move $share'],
      ]);
    });

    testWidgets('the pointers show On or Off and where the song is', (tester) async {
      await show(tester);
      double tune() => pointer(tester, areas.last).degreesNow();
      expect(pointer(tester, keyOf('Pause')).degreesNow(), 40);
      expect(tune(), -75);
      song.progress.value = const DeskProgress(Duration(seconds: 200), Duration(seconds: 200));
      expect(tune(), 150);
      song.progress.value = const DeskProgress(Duration.zero, Duration(seconds: 200));
      expect(tune(), -150);

      await show(tester, isPlaying: false);
      await pumpFrames(tester, const Duration(milliseconds: 300));
      expect(pointer(tester, keyOf('Play')).degreesNow(), -40);
    });

    testWidgets('large words under the knobs stay as wide as the knobs', (tester) async {
      await show(tester, textScale: largeTextScale);
      for (final (label, part) in [('OFF · ON', keyOf('Pause')), ('TUNE', areas.last)]) {
        final word = tester.getRect(find.text(label));
        final knob = tester.getRect(part);
        expect(word.left, greaterThanOrEqualTo(knob.left - 0.1));
        expect(word.right, lessThanOrEqualTo(knob.right + 0.1));
        expect(word.top, greaterThan(knob.bottom));
      }
    });

    testWidgets('a screen reader gets one slider and three buttons, and no printed words', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await show(tester);
      for (final label in ['Previous', 'Pause', 'Next', 'Position in song']) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
      expect(find.bySemanticsLabel(RegExp('TUNE|OFF')), findsNothing);
      semantics.dispose();
    });
  });
}

/// The needle's place on the upright dial, which is 304 wide and 88 high.
RRect _needleAt(double share, {required double width}) => RRect.fromRectAndRadius(
  Rect.fromLTWH(18 + 268 * share, 6, width, 76),
  const Radius.circular(1.5),
);
