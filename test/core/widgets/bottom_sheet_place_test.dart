import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/fading_scroll_edges.dart';

import '../ui_test_kit.dart';

final _glass = find.byWidgetPredicate(
  (widget) => widget is GlassPane && widget.kind == GlassKind.sheet,
);

void main() {
  setUpAll(loadAppFonts);

  Future<Size> open(
    WidgetTester tester, {
    double systemBar = 0,
    double contentHeight = 80,
    double keyboard = 0,
  }) async {
    usePhoneWindow(tester);
    final ratio = tester.view.devicePixelRatio;
    tester.view.padding = FakeViewPadding(bottom: systemBar * ratio);
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard * ratio);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      themedApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppBottomSheet<void>(
              context: context,
              builder: (_) => BottomSheetFrame(
                title: 'Pick one',
                footer: const SizedBox(key: Key('footer'), height: 48),
                child: SizedBox(key: const Key('content'), height: contentHeight),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return tester.view.physicalSize / ratio;
  }

  testWidgets('a sheet is glass, 8 from the sides and the bottom', (tester) async {
    final screen = await open(tester, systemBar: 24);
    final sheet = tester.getRect(_glass);
    expect(sheet.left, 8);
    expect(sheet.right, screen.width - 8);
    expect(sheet.bottom, screen.height - 8);
    // Under the buttons: 4 + the body's 16 + the sheet's 12.
    expect(sheet.bottom - tester.getRect(find.byKey(const Key('footer'))).bottom, 32);
  });

  testWidgets('its buttons stay clear of a phone with three navigation buttons', (tester) async {
    final screen = await open(tester, systemBar: 48);
    expect(
      tester.getRect(find.byKey(const Key('footer'))).bottom,
      lessThanOrEqualTo(screen.height - 48),
    );
  });

  testWidgets('it sits 8 above the keyboard', (tester) async {
    final screen = await open(tester, keyboard: 300);
    expect(tester.getRect(_glass).bottom, screen.height - 300 - 8);
  });

  testWidgets('a long one is 86% of the screen high, and fades out above its buttons', (
    tester,
  ) async {
    final screen = await open(tester, contentHeight: 3000);
    expect(tester.getRect(_glass).height, moreOrLessEquals(screen.height * 0.86, epsilon: 0.5));
    final edges = tester.widget<FadingScrollEdges>(find.byType(FadingScrollEdges));
    expect((edges.hasTop, edges.hasBottom), (true, true));

    await tester.drag(find.byType(FadingScrollEdges), const Offset(0, -4000));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(const Key('content'))).bottom,
      lessThanOrEqualTo(tester.getRect(find.byKey(const Key('footer'))).top),
      reason: 'the end can be scrolled clear of the buttons',
    );
  });
}
