import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/core/widgets/app_nav_rail.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/pill_button.dart';

import '../ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  const labels = ['Home', 'Library', 'Playlists'];
  for (final (name, bar) in [
    ('bottom bar', AppBottomNav(labels: labels, selectedIndex: 0, onSelected: (_) {})),
    ('rail', AppNavRail(labels: labels, selectedIndex: 0, onSelected: (_) {})),
  ]) {
    testWidgets('the words of the $name are all the same size at 200% text', (tester) async {
      usePhoneWindow(tester, size: const Size(360, 800));
      await tester.pumpWidget(
        themedApp(
          Align(alignment: Alignment.bottomLeft, child: bar),
          textScale: largeTextScale,
        ),
      );
      // With the shrinking of a word that does not fit.
      final heights = {
        for (final label in labels)
          (tester.getBottomLeft(find.text(label)).dy - tester.getTopLeft(find.text(label)).dy)
              .toStringAsFixed(1),
      };
      expect(heights, hasLength(1));
    });
  }

  testWidgets('sheet buttons share a row, and stand below each other when a word needs more', (
    tester,
  ) async {
    usePhoneWindow(tester, size: const Size(360, 800));
    Future<(Rect, Rect)> pump(double textScale) async {
      await tester.pumpWidget(
        themedApp(
          Center(
            child: SheetActions(
              children: [
                PillButton(label: 'Clear all', onPressed: () {}),
                PillButton(label: 'Show all 104 songs', onPressed: () {}),
              ],
            ),
          ),
          textScale: textScale,
        ),
      );
      expectTextWhole(tester, find.text('Show all 104 songs'));
      final buttons = find.byType(PillButton);
      return (tester.getRect(buttons.first), tester.getRect(buttons.last));
    }

    final (clear, show) = await pump(1);
    expect((show.left, show.width), (clear.right + 8, clear.width));
    final (clearAbove, showBelow) = await pump(largeTextScale);
    expect((showBelow.top, showBelow.width), (clearAbove.bottom + 8, 360));
  });
}
