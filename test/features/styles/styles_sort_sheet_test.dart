import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/features/styles/styles_sort.dart';
import 'package:music_player/features/styles/styles_sort_sheet.dart';

import '../../core/ui_test_kit.dart';

void main() {
  // The Library Sort sheet had 84 dp rows: ListTile's content padding came on top of its
  // 64 dp minimum height (design review A07). The Sort styles sheet uses the same rows.
  testWidgets('Sort styles: each order row is 64 dp high', (tester) async {
    await tester.pumpWidget(
      ProviderScope(child: themedApp(const SingleChildScrollView(child: StylesSortSheet()))),
    );
    await tester.pumpAndSettle();

    final rows = find.byType(OptionRadioRow<StylesSort>);
    expect(rows, findsNWidgets(StylesSort.values.length));
    for (final row in rows.evaluate()) {
      expect(tester.getSize(find.byWidget(row.widget)).height, 64);
    }
  });
}
