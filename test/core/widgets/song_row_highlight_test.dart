import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';

import '../ui_test_kit.dart';

void main() {
  testWidgets('the highlight covers the whole width, and the ⋮ keeps its own tap', (tester) async {
    usePhoneWindow(tester);
    var rowTaps = 0;
    var moreTaps = 0;
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SongRow(
              title: 'Made-up Song',
              artist: 'Made-up Artist',
              duration: const Duration(minutes: 3),
              cover: const CoverArt(seedKey: '1', title: 'Made-up Song'),
              onTap: () => rowTaps++,
              onMore: () => moreTaps++,
            ),
          ),
        ),
      ),
    );
    final row = find.byType(SongRow);
    final ink = find.descendant(of: row, matching: find.byType(InkWell)).first;
    expect(tester.getRect(ink), tester.getRect(row));
    final colors = Theme.of(tester.element(row)).colorScheme;
    expect(
      tester.widget<InkWell>(ink).overlayColor!.resolve({WidgetState.pressed}),
      colors.onSurface.withValues(alpha: 0.05),
    );
    Color behindRow() => tester
        .widget<ColoredBox>(find.descendant(of: row, matching: find.byType(ColoredBox)).first)
        .color;
    expect(behindRow(), Colors.transparent);
    final finger = await tester.press(find.byType(IconButton));
    await tester.pump(const Duration(milliseconds: 150));
    expect(behindRow(), colors.onSurface.withValues(alpha: 0.05), reason: 'the ⋮ is pressed');
    await finger.cancel();
    await tester.pump();
    expect(behindRow(), Colors.transparent);
    await tester.tap(find.byType(IconButton));
    expect((rowTaps, moreTaps), (0, 1));
    await tester.tap(find.text('Made-up Song'));
    expect((rowTaps, moreTaps), (1, 1));
  });
}
