import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';

import '../double_tap.dart';
import '../ui_test_kit.dart';

void main() {
  testWidgets('the second tap on a sheet\'s button does not press the page below', (tester) async {
    usePhoneWindow(tester);
    var pressed = 0;
    await tester.pumpWidget(
      themedApp(
        Builder(
          builder: (context) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => pressed++,
            onLongPress: () => showAppBottomSheet<void>(
              context: context,
              builder: (sheet) => BottomSheetFrame(
                title: 'Pick one',
                child: TextButton(onPressed: () => Navigator.pop(sheet), child: const Text('Add')),
              ),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await tester.longPressAt(const Offset(100, 100));
    await tester.pumpAndSettle();
    final button = tester.getCenter(find.text('Add'));
    await tester.tapAt(button);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(button);
    }
    expect(pressed, 0);
    await tester.pumpAndSettle();
    expect(find.text('Add'), findsNothing);
    await tester.tapAt(button);
    expect(pressed, 1);
  });

  testWidgets('a double tap on the button that opens a sheet leaves it open', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        Builder(
          builder: (context) => Align(
            alignment: Alignment.topCenter,
            child: TextButton(
              onPressed: () => showAppBottomSheet<void>(
                context: context,
                builder: (_) => const BottomSheetFrame(title: 'Pick one', child: Text('Add')),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await doubleTap(tester, find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Add'), findsOneWidget);
    await tester.tapAt(tester.getCenter(find.text('Open', skipOffstage: false)));
    await tester.pumpAndSettle();
    expect(find.text('Add'), findsNothing);
  });
}
