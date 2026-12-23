import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/page_bar.dart';

import '../ui_test_kit.dart';

/// A phone held sideways has about 150 dp above the keyboard, and the floating bar takes 92 of them.
void main() {
  const pixelRatio = 2.625;
  const systemBars = FakeViewPadding(left: 137, top: 74, bottom: 63);
  const keyboard = FakeViewPadding(bottom: 686);
  const fieldHeight = 56.0;

  setUpAll(loadAppFonts);

  Future<void> open(WidgetTester tester, {required double above}) async {
    tester.view.physicalSize = const Size(2340, 1080);
    tester.view.devicePixelRatio = pixelRatio;
    tester.view.padding = systemBars;
    tester.view.viewPadding = systemBars;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      themedApp(
        PageScaffold(
          title: 'Page',
          body: PageListView(
            children: [
              SizedBox(height: above),
              Builder(
                builder: (context) => TextField(
                  scrollPadding: pageFieldScrollPadding(context),
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                  ),
                ),
              ),
              const SizedBox(height: 900),
            ],
          ),
        ),
      ),
    );
  }

  for (final above in [20.0, 200.0, 500.0]) {
    testWidgets('sideways, $above dp down the page: typing keeps the field under the bar', (
      tester,
    ) async {
      await open(tester, above: above);
      await tester.scrollUntilVisible(
        find.byType(TextField),
        50,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.showKeyboard(find.byType(TextField));
      // The keyboard slides in.
      for (final share in [0.3, 0.7, 1.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard.bottom * share);
        await tester.pump(const Duration(milliseconds: 80));
      }
      await tester.pumpAndSettle();
      tester.testTextInput.enterText('Rainy Loop');
      await tester.pumpAndSettle();

      final field = tester.getRect(find.byType(TextField));
      final bar = tester.getRect(find.byType(PageBar));
      final keyboardTop = (1080 - keyboard.bottom) / pixelRatio;
      expect(field.height, closeTo(fieldHeight, 5));
      expect(field.top, greaterThanOrEqualTo(bar.bottom));
      expect(field.bottom, lessThanOrEqualTo(keyboardTop + 1));
    });
  }
}
