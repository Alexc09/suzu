import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/page_bar.dart';

import '../ui_test_kit.dart';
import 'scrollbar_kit.dart';

/// The scrollbar of a [PageListView]: every page with one has it.
void main() {
  setUpAll(loadAppFonts);

  const buttonHeight = 80.0;

  Future<void> open(WidgetTester tester, {required int cards, bool hasButtons = false}) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        PageScaffold(
          title: 'Page',
          bottomBar: hasButtons
              ? const PageBottomBar(
                  child: SizedBox(height: buttonHeight, child: Text('Save')),
                )
              : null,
          body: PageListView(
            children: [
              for (var i = 0; i < cards; i++)
                SizedBox(height: 90 + 60.0 * (i % 3), child: Text('Card $i')),
            ],
          ),
        ),
      ),
    );
  }

  for (final hasButtons in [false, true]) {
    testWidgets(
      'the thumb goes from under the bar to ${hasButtons ? 'above the buttons' : 'the end'}',
      (tester) async {
        await open(tester, cards: 40, hasButtons: hasButtons);
        expect(tester.thumb, isNull);
        await tester.showThumb(find.byType(ListView));
        final finger = await tester.takeThumb();
        await tester.moveThumb(finger, 900);
        final foot = hasButtons
            ? tester.getTopLeft(find.byType(PageBottomBar)).dy
            : phoneSize.height;
        expect(tester.thumb!.bottom, inInclusiveRange(foot - 8, foot));
        expect(find.text('Card 39'), findsOneWidget);
        await tester.moveThumb(finger, -1000);
        final barEnd = tester.getBottomLeft(find.byType(PageBar)).dy;
        expect(tester.thumb!.top, inInclusiveRange(barEnd, barEnd + 8));
        expect(tester.getTopLeft(find.text('Card 0')).dy, barEnd);
        await finger.up();
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets('a page that fits has none', (tester) async {
    await open(tester, cards: 3);
    await tester.showThumb(find.byType(ListView));
    expect(tester.thumb, isNull);
  });
}
