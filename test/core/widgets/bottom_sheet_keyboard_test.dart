import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';

import '../ui_test_kit.dart';

/// Review R2-G01: a short sheet with a text field ("Pick labels") dropped behind the keyboard.
void main() {
  const keyboardHeight = 300.0;
  const pixelRatio = 2.625;

  Future<double> openShortSheet(WidgetTester tester, {required ValueSetter<double> seenInset}) async {
    useS23Window(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboardHeight * pixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(
      themedApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppBottomSheet<void>(
              context: context,
              builder: (sheetContext) {
                seenInset(MediaQuery.viewInsetsOf(sheetContext).bottom);
                return const BottomSheetFrame(
                  title: 'Pick labels',
                  child: TextField(key: Key('field')),
                );
              },
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return tester.view.physicalSize.height / pixelRatio;
  }

  testWidgets('a short sheet sits above the keyboard', (tester) async {
    final screenHeight = await openShortSheet(tester, seenInset: (_) {});
    final keyboardTop = screenHeight - keyboardHeight;
    expect(tester.getRect(find.byKey(const Key('field'))).bottom, lessThanOrEqualTo(keyboardTop));
    expect(tester.getRect(find.text('Pick labels')).top, lessThan(keyboardTop));
  });

  testWidgets('the sheet itself sees no keyboard inset, so it never adds it twice', (tester) async {
    var inset = -1.0;
    await openShortSheet(tester, seenInset: (value) => inset = value);
    expect(inset, 0);
  });
}
