import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';

import '../double_tap.dart';
import '../ui_test_kit.dart';

void main() {
  late int undoCount;

  Future<void> showMessage(WidgetTester tester) async {
    undoCount = 0;
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          key: UniqueKey(),
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showAppSnackBar(context, message: 'Removed', onUndo: () => undoCount++),
              child: const Text('Show'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pump();
  }

  /// Where the word Undo is drawn now, with the message's motion.
  Offset drawn(WidgetTester tester) {
    final box = tester.renderObject<RenderBox>(find.text('Undo'));
    return MatrixUtils.transformPoint(box.getTransformTo(null), box.size.center(Offset.zero));
  }

  testWidgets('Undo takes a tap at any moment of the slide, at its place and where it is drawn', (
    tester,
  ) async {
    await showMessage(tester);
    await tester.pumpAndSettle();
    final atRest = drawn(tester);

    for (var ms = 0; ms <= 480; ms += 16) {
      await showMessage(tester);
      await tester.pump(Duration(milliseconds: ms));
      await tester.tapAt(atRest);
      expect(undoCount, 1, reason: 'at its place after $ms ms');
      await showMessage(tester);
      await tester.pump(Duration(milliseconds: ms));
      if (ms == 0) {
        // Drawn 24 lower for this one frame, just past the button's place.
        expect(drawn(tester).dy, greaterThan(atRest.dy + 20));
        continue;
      }
      await tester.tapAt(drawn(tester));
      expect(undoCount, 1, reason: 'where it is drawn after $ms ms');
    }
  });

  testWidgets('a finger that lands during the slide and lifts after it counts', (tester) async {
    await showMessage(tester);
    await tester.pump(const Duration(milliseconds: 32));
    final finger = await tester.startGesture(drawn(tester));
    await tester.pump(const Duration(milliseconds: 300));
    await finger.up();
    expect(undoCount, 1);
  });

  testWidgets('without animations a double tap on Undo does not press the page below', (
    tester,
  ) async {
    usePhoneWindow(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    var undone = 0;
    var pressed = 0;
    await tester.pumpWidget(
      themedApp(
        Builder(
          builder: (context) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => pressed++,
            onLongPress: () => showAppSnackBar(context, message: 'Gone', onUndo: () => undone++),
            child: const SizedBox.expand(),
          ),
        ),
        disableAnimations: true,
      ),
    );
    await tester.longPressAt(const Offset(100, 100));
    await tester.pumpAndSettle();
    await doubleTap(tester, find.text('Undo'));
    expect((undone, pressed), (1, 0));
  });
}
