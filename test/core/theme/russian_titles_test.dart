import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_typography.dart';

import '../ui_test_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  double width(String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    addTearDown(painter.dispose);
    return painter.width;
  }

  test('Figtree has no Russian letters: titles are drawn with the body font', () {
    final title = buildAppTextTheme().displaySmall!;
    expect(title.fontFamily, AppFonts.display);
    final inBodyFont = title.copyWith(fontFamily: AppFonts.body);
    expect(width('Библиотека', title), width('Библиотека', inBodyFont));
    expect(width('Library', title), isNot(width('Library', inBodyFont)));
  });
}
