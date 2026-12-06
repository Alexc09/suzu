import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/features/search/search_blocks.dart';
import 'package:music_player/features/search/search_blocks_parts.dart';

import '../../core/ui_test_kit.dart';

/// Search's building-blocks row flows sideways like the design's `.sq-row`: blocks, "and" / "or",
/// "+ Add" and "Clear all" side by side, each as wide as its text (design review A04: each stood
/// on its own line with a full-width tap area).
void main() {
  setUpAll(loadAppFonts);

  const vocals = SearchBlockKey.vocals;
  const japanese = SearchBlockKey(SearchBlockKind.language, 'ja');

  for (final (name, physical) in [
    ('portrait', const Size(1080, 2340)),
    ('landscape', const Size(2340, 1080)),
  ]) {
    testWidgets('two blocks, "and", + Add and Clear all share one row ($name)', (tester) async {
      usePhoneWindow(tester, size: physical / 2.625, pixelRatio: 2.625);
      final blocks = [vocals, japanese].fold(const <SearchBlock>[], addSearchBlock);
      await tester.pumpWidget(
        themedApp(
          Align(
            alignment: Alignment.topLeft,
            child: SearchBlocksRow(
              blocks: blocks,
              quickKeys: const [],
              onAdd: (_) {},
              onRemove: (_) {},
              onFlip: (_) {},
              onClear: () {},
              onOpenPicker: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      // Each part's tap area: the GestureDetector around its 32 dp chip.
      Rect tapArea(String text) => tester.getRect(
        find.ancestor(of: find.text(text), matching: find.byType(GestureDetector)).first,
      );
      final parts = [
        tapArea('Vocals'),
        tapArea('and'),
        tapArea('Japanese'),
        tapArea('Add'),
        tapArea('Clear all'),
      ];
      expect(parts.first.left, AppSpacing.listSide, reason: 'the row starts at the side margin');
      // Vocals, "and", Japanese and + Add fit on the first line; Clear all follows them, or
      // starts the next line at the side margin when the screen is narrow (design `.sq-row`
      // wraps too).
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
}
