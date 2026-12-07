import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/features/search/search_blocks.dart';
import 'package:music_player/features/search/search_blocks_parts.dart';
import 'package:music_player/features/styles/styles_chips.dart';
import 'package:music_player/features/styles/styles_state.dart';

import '../../core/ui_test_kit.dart';

/// Small chips stand as close as the design draws them, and still take taps in the space around
/// them (design tonal-styles.css `.sty-chips`, tonal-search-query.css `.sq-row`).
void main() {
  setUpAll(loadAppFonts);

  testWidgets('Styles chips: rows 40 apart, a tap just above a chip opens it', (tester) async {
    usePhoneWindow(tester, size: const Size(200, 400));
    final opened = <String>[];
    await tester.pumpWidget(
      themedApp(
        Align(
          alignment: Alignment.topLeft,
          child: StylesChipBlock(
            children: [
              for (final mood in ['happy', 'relaxed', 'party'])
                StylesTagChip(
                  label: LabelWithCount(LabelKey(LabelKind.mood, mood), 12),
                  isAnalysing: false,
                  onTap: () => opened.add(mood),
                ),
            ],
          ),
        ),
      ),
    );
    final first = tester.getRect(find.byType(StylesTagChip).at(0));
    final second = tester.getRect(find.byType(StylesTagChip).at(1));
    expect(first.height, 32);
    expect(second.top - first.top, 40);
    await tester.tapAt(first.topCenter - const Offset(0, 6));
    await tester.tapAt(second.topCenter - const Offset(0, 2));
    expect(opened, ['happy', 'relaxed']);
    await expectAccessibleTapTargets(tester);
  });

  testWidgets('Search blocks: rows 44 apart, 12 above and 6 below', (tester) async {
    usePhoneWindow(tester, size: const Size(200, 400));
    final removed = <SearchBlockKey>[];
    const party = SearchBlockKey(SearchBlockKind.mood, 'party');
    await tester.pumpWidget(
      themedApp(
        Align(
          alignment: Alignment.topLeft,
          child: SearchBlocksRow(
            blocks: const [
              SearchBlockKey(SearchBlockKind.language, 'ja'),
              party,
            ].fold(const [], addSearchBlock),
            onRemove: removed.add,
            onFlip: (_) {},
            onClear: () {},
          ),
        ),
      ),
    );
    Rect chip(String name) =>
        tester.getRect(find.ancestor(of: find.text(name), matching: find.byType(Ink)).first);
    expect((chip('Japanese').top, chip('Japanese').height), (12, 32));
    expect(chip('Party').top - chip('Japanese').top, 44);
    expect(tester.getRect(find.byType(SearchBlocksRow)).bottom - chip('Party').bottom, 6);
    await tester.tapAt(chip('Party').bottomCenter + const Offset(0, 4));
    expect(removed, [party]);
    await expectAccessibleTapTargets(tester);
  });
}
