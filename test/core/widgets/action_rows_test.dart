import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/action_rows.dart';
import 'package:music_player/core/widgets/dashed_border.dart';

import '../ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final variant in themeVariants) {
    testWidgets('a dashed action row with its small line, never cut · ${variant.name}', (
      tester,
    ) async {
      usePhoneWindow(tester);
      var taps = 0;
      await tester.pumpWidget(
        themedApp(
          ActionRows(
            children: [
              ActionRowButton(
                icon: AppIcons.createNewFolder,
                title: 'Add a folder',
                subtitle: 'Like a folder on an SD card',
                onTap: () => taps++,
              ),
              ActionRowButton(icon: AppIcons.add, title: 'New playlist', onTap: () {}),
            ],
          ),
          brightness: variant.brightness,
          textScale: variant.textScale,
          disableAnimations: true,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Like a folder on an SD card'), findsOneWidget);

      // Look 1 "Dashed outline": no fill, a dashed line, at least 56 high, left-aligned words.
      final box = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(ActionRowButton).first,
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((box) => box.decoration)
          .whereType<ShapeDecoration>()
          .single;
      expect(box.shape, isA<DashedRoundedBorder>());
      expect(box.color, isNull);
      for (final row in tester.widgetList(find.byType(ActionRowButton))) {
        expect(tester.getSize(find.byWidget(row)).height, greaterThanOrEqualTo(56));
      }
      final rowLeft = tester.getTopLeft(find.byType(ActionRowButton).first).dx;
      expect(tester.getTopLeft(find.text('Add a folder')).dx - rowLeft, 16 + 24 + 16);

      await tester.tap(find.text('Add a folder'));
      expect(taps, 1);
      await expectAccessibleTapTargets(tester);
    });
  }
}
