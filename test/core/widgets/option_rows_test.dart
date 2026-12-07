import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/option_rows.dart';

import '../ui_test_kit.dart';

void main() {
  Widget list(int picked) => themedApp(
    Scaffold(
      body: RadioGroup<int>(
        groupValue: picked,
        onChanged: (_) {},
        child: OptionList(
          children: [
            for (final value in [0, 1])
              OptionRadioRow<int>(
                value: value,
                isPicked: value == picked,
                icon: AppIcons.album,
                title: 'Choice $value',
                subtitle: 'What it does',
                onPicked: (_) {},
              ),
          ],
        ),
      ),
    ),
  );

  BoxDecoration decorationOf(WidgetTester tester, Finder container) =>
      tester
              .widget<DecoratedBox>(
                find.descendant(of: container, matching: find.byType(DecoratedBox)).first,
              )
              .decoration
          as BoxDecoration;

  testWidgets('sizes of the design: 8 beside the list, rows 64 and 2 apart, tile 40', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(list(0));
    final rows = find.byType(OptionRow);
    final first = tester.getRect(rows.at(0));
    expect(first.left, 8);
    expect(first.height, 64);
    expect(tester.getRect(rows.at(1)).top - first.bottom, 2);
    final tile = tester.getRect(find.byType(OptionIconTile).first);
    expect(tile.size, const Size(40, 40));
    expect(tile.left - first.left, 12);
    expect(tester.getRect(find.text('Choice 0')).left - tile.right, 14);
  });

  testWidgets('the picked row and its tile change colour in 220 ms', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(list(0));
    final colors = Theme.of(tester.element(find.byType(OptionList))).colorScheme;
    final tiles = find.byType(OptionIconTile);
    expect(decorationOf(tester, tiles.at(0)).color, colors.primary);
    expect(decorationOf(tester, tiles.at(1)).color, colors.secondaryContainer);
    expect(
      decorationOf(tester, find.byType(OptionRow).at(0)).color,
      colors.primary.withValues(alpha: 0.1),
    );

    await tester.pumpWidget(list(1));
    await tester.pump(const Duration(milliseconds: 110));
    expect(decorationOf(tester, tiles.at(1)).color, isNot(colors.primary));
    await tester.pump(const Duration(milliseconds: 110));
    expect(decorationOf(tester, tiles.at(1)).color, colors.primary);
    expect(decorationOf(tester, tiles.at(0)).color, colors.secondaryContainer);
  });
}
