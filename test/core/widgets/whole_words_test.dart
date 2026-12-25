import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/whole_words.dart';

import '../ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<RenderParagraph> pumpIn(
    WidgetTester tester,
    double width, {
    String text = 'Lautstärkeangleichung an',
    bool isOneLine = false,
  }) async {
    final words = Text(text, style: const TextStyle(fontSize: 32));
    await tester.pumpWidget(
      themedApp(
        Center(
          child: SizedBox(
            width: width,
            child: isOneLine ? WholeWords.oneLine(child: words) : WholeWords(child: words),
          ),
        ),
      ),
    );
    return tester.renderObject<RenderParagraph>(find.text(text));
  }

  testWidgets('a word wider than the room is drawn smaller, not broken', (tester) async {
    final paragraph = await pumpIn(tester, 200);
    expect(
      paragraph.size.width,
      greaterThanOrEqualTo(paragraph.getMinIntrinsicWidth(double.infinity)),
    );
    expect(tester.getRect(find.byType(WholeWords)).width, 200);
    expect(tester.getRect(find.text('Lautstärkeangleichung an')).width, closeTo(200, 0.01));
  });

  testWidgets('text with room for its words keeps its size and wraps', (tester) async {
    final paragraph = await pumpIn(tester, 200, text: 'Leise Songs an');
    expect(tester.getSize(find.byType(WholeWords)).height, paragraph.size.height);
    expect(paragraph.size.width, lessThanOrEqualTo(200));
  });

  testWidgets('oneLine draws the whole text on one line', (tester) async {
    final paragraph = await pumpIn(tester, 200, isOneLine: true);
    expect(
      paragraph.size.width,
      greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity)),
    );
  });
}
