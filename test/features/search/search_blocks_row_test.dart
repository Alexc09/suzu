import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/features/search/search_blocks.dart';
import 'package:music_player/features/search/search_blocks_parts.dart';
import 'package:music_player/features/search/search_results_top.dart';

import '../../core/ui_test_kit.dart';

/// Search's building-blocks row flows sideways like the design's `.sq-row`: blocks, "and" / "or"
/// and "Clear all" side by side, each as wide as its text (design review A04: each stood
/// on its own line with a full-width tap area).
void main() {
  setUpAll(loadAppFonts);

  const vocals = SearchBlockKey.vocals;
  const japanese = SearchBlockKey(SearchBlockKind.language, 'ja');

  for (final (name, physical) in [
    ('portrait', const Size(1080, 2340)),
    ('landscape', const Size(2340, 1080)),
  ]) {
    testWidgets('two blocks, "and" and Clear all share one row ($name)', (tester) async {
      usePhoneWindow(tester, size: physical / 2.625, pixelRatio: 2.625);
      final blocks = [vocals, japanese].fold(const <SearchBlock>[], addSearchBlock);
      await tester.pumpWidget(
        themedApp(
          Align(
            alignment: Alignment.topLeft,
            child: SearchBlocksRow(
              blocks: blocks,
              onRemove: (_) {},
              onFlip: (_) {},
              onClear: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      // Each part's tap area: the GestureDetector around its 32 dp chip.
      Rect tapArea(String text) => tester.getRect(
        find.ancestor(of: find.text(text), matching: find.byType(GestureDetector)).first,
      );
      final parts = [tapArea('Vocals'), tapArea('and'), tapArea('Japanese'), tapArea('Clear all')];
      expect(parts.first.left, AppSpacing.listSide, reason: 'the row starts at the side margin');
      for (var i = 1; i < parts.length; i++) {
        final isSameLine = (parts[i].center.dy - parts[i - 1].center.dy).abs() < 1;
        if (i < parts.length - 1) expect(isSameLine, isTrue, reason: 'part $i is on line 1');
        if (isSameLine) {
          expect(parts[i].left, greaterThan(parts[i - 1].right), reason: 'part $i follows');
        } else {
          expect(parts[i].left, AppSpacing.listSide, reason: 'a new line starts at the margin');
        }
      }
      expect(parts.first.width, lessThan(160), reason: 'a block is as wide as its name');
    });
  }

  testWidgets('"Clear all" moves to the end of the sentence exactly when the row is full', (
    tester,
  ) async {
    const jPop = SearchBlockKey(SearchBlockKind.style, 'Pop---J-pop');
    const kPop = SearchBlockKey(SearchBlockKind.style, 'Pop---K-pop');
    final blocks = [jPop, kPop, japanese].fold(const <SearchBlock>[], addSearchBlock);
    final places = <bool>{};
    for (var width = 300.0; width <= 460; width += 4) {
      usePhoneWindow(tester, size: Size(width, 800));
      await tester.pumpWidget(
        themedApp(
          Column(
            children: [
              SearchBlocksRow(blocks: blocks, onRemove: (_) {}, onFlip: (_) {}, onClear: () {}),
              SearchBlocksSentence(
                blocks: blocks,
                typed: '',
                songCount: 104,
                onOpenPage: null,
                onClear: () {},
              ),
            ],
          ),
        ),
      );
      final clear = find.text('Clear all');
      expect(clear, findsOneWidget);
      final isInRow = find
          .descendant(of: find.byType(SearchBlocksRow), matching: clear)
          .evaluate()
          .isNotEmpty;
      places.add(isInRow);
      if (isInRow) {
        expect(
          tester.getCenter(clear).dy,
          moreOrLessEquals(tester.getCenter(find.text('Japanese')).dy, epsilon: 1),
          reason: 'never alone on a line at $width',
        );
      } else {
        expect(tester.getRect(clear).right, width - AppSpacing.lg - 6);
      }
    }
    expect(places, {true, false});
  });
}
