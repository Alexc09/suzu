import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';

import '../ui_test_kit.dart';
import 'scrollbar_kit.dart';

/// The scrollbar of a sheet: every sheet that is laid out by `SheetLayout` has it.
void main() {
  setUpAll(loadAppFonts);

  final list = find.byType(SingleChildScrollView);

  Future<void> open(WidgetTester tester, {required int rows, double textScale = 1}) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        textScale: textScale,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppBottomSheet<void>(
              context: context,
              builder: (_) => BottomSheetFrame(
                title: 'Pick one',
                footer: const SizedBox(key: Key('footer'), height: 48),
                child: Column(
                  children: [
                    for (var i = 0; i < rows; i++) SizedBox(height: 56, child: Text('Row $i')),
                  ],
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  for (final (name, textScale) in [('', 1.0), (', very large text', 2.0)]) {
    testWidgets('the thumb goes through the whole sheet and never closes it$name', (tester) async {
      await open(tester, rows: 60, textScale: textScale);
      final top = tester.getTopLeft(find.byType(BottomSheetFrame));
      await tester.showThumb(list);
      final area = tester.getRect(list);
      expect(area.contains(tester.thumb!.topLeft), isTrue);
      final finger = await tester.takeThumb();
      await tester.moveThumb(finger, 700);
      expect(tester.getTopLeft(find.byType(BottomSheetFrame)), top);
      expect(tester.getRect(find.text('Row 59')).bottom, lessThanOrEqualTo(area.bottom));
      expect(tester.thumb!.bottom, inInclusiveRange(area.bottom - 8, area.bottom));
      await tester.moveThumb(finger, -800);
      expect(tester.state<ScrollableState>(find.byType(Scrollable).last).position.pixels, 0);
      await finger.up();
      await tester.pump();

      // The list is at its top now, where a pull down on the rows closes the sheet.
      await tester.flingFrom(tester.thumb!.center, const Offset(0, 300), 3000);
      await tester.pumpAndSettle();
      expect(find.text('Pick one', skipOffstage: false), findsOneWidget);
      expect(tester.getTopLeft(find.byType(BottomSheetFrame)), top);
      expect(
        tester.state<ScrollableState>(find.byType(Scrollable).last).position.pixels,
        greaterThan(300),
      );
    });
  }

  testWidgets('beside the thumb a pull down still closes the sheet', (tester) async {
    await open(tester, rows: 60);
    await tester.fling(find.text('Pick one'), const Offset(0, 400), 3000);
    await tester.pumpAndSettle();
    expect(find.text('Pick one'), findsNothing);
  });

  testWidgets('a short sheet has none, and is as high as before', (tester) async {
    await open(tester, rows: 3);
    await tester.showThumb(list);
    expect(tester.thumb, isNull);
    expect(tester.getSize(list).height, 3 * 56);
  });
}
