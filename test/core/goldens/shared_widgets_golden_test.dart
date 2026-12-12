import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';

import '../ui_test_kit.dart';
import '../widgets/sample_widgets.dart';

/// Screenshots of the main shared widgets at the design's 412 dp width, light and dark.
/// Regenerate with `flutter test --update-goldens test/core/goldens` and look at every changed
/// pixel before keeping the new file.
void main() {
  setUpAll(loadAppFonts);

  for (final (name, brightness, theme) in const [
    ('light', Brightness.light, AppThemeChoice.system),
    ('dark', Brightness.dark, AppThemeChoice.system),
    // Fox is always light: apricot pages, dark tiles and the mini player in Bright orange.
    ('fox', Brightness.light, AppThemeChoice.fox),
  ]) {
    testWidgets('shared widgets · $name', (tester) async {
      usePhoneWindow(tester, size: const Size(412, 1700));
      await tester.pumpWidget(
        themedApp(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final name in const [
                'top bar',
                'section headers',
                'song row',
                'AI tag chips',
                'mix card',
                'album card',
                'empty state',
                'list skeleton',
                'mini player',
                'bottom navigation',
              ])
                Align(alignment: Alignment.centerLeft, child: sharedWidgetSamples[name]!()),
            ],
          ),
          brightness: brightness,
          theme: theme,
          disableAnimations: true,
        ),
      );
      await tester.pump();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('shared_widgets_$name.png'));
    });
  }
}
