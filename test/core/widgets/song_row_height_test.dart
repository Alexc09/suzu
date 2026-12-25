import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';

import '../ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final textScale in [1.0, 1.3, 2.0]) {
    testWidgets('the least height is that of a row with a title of one line, text $textScale', (
      tester,
    ) async {
      usePhoneWindow(tester);
      late double least;
      Widget row(String title) => SongRow(
        title: title,
        artist: 'Night Bus',
        duration: const Duration(minutes: 3),
        cover: CoverArt(seedKey: title, title: title),
        onTap: () {},
        onMore: () {},
      );
      await tester.pumpWidget(
        themedApp(
          Scaffold(
            body: ListView(
              children: [
                Builder(
                  builder: (context) {
                    least = SongRow.leastHeightOf(context);
                    return const SizedBox();
                  },
                ),
                row('Rain'),
                row('Paper Lanterns and the Quiet Harbour of the Evening Tide'),
              ],
            ),
          ),
          textScale: textScale,
        ),
      );
      final rows = find.byType(SongRow);
      expect(tester.getSize(rows.first).height, moreOrLessEquals(least, epsilon: 0.01));
      expect(tester.getSize(rows.last).height, greaterThanOrEqualTo(least));
    });
  }
}
