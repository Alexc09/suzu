import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/album_card.dart';
import 'package:music_player/features/library/group_tabs.dart';
import 'package:music_player/features/library/library_groups.dart';

import '../../core/ui_test_kit.dart';

/// Library › Albums: each card is only as tall as its cover, two title lines and the count.
void main() {
  setUpAll(loadAppFonts);

  for (final textScale in [1.0, largeTextScale]) {
    testWidgets('no empty band under the count, no overflow (text ×$textScale)', (tester) async {
      usePhoneWindow(tester, size: const Size(1080, 2340) / 2.625, pixelRatio: 2.625);
      await tester.pumpWidget(
        ProviderScope(
          child: themedApp(
            const CustomScrollView(
              slivers: [
                AlbumsTabSliver(
                  albums: [
                    SongGroup(
                      name: 'A Made-up Album Name Long Enough To Need Two Lines',
                      songIds: [1, 2],
                    ),
                    SongGroup(name: 'Short', songIds: [3]),
                    // A row of two one-line titles (R1-B17 re-check, round 2).
                    SongGroup(name: 'Tiny', songIds: [4, 5, 6]),
                    SongGroup(name: 'Wee', songIds: [7, 8, 9, 10]),
                  ],
                ),
              ],
            ),
            textScale: textScale,
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      final card = tester.getRect(find.byType(AlbumCard).first);
      final count = tester.getRect(find.text('2 songs'));
      // The card's own bottom padding is 12; allow a few dp for line-height rounding.
      expect(card.bottom - count.bottom, lessThan(20), reason: 'card $card, count $count');
      for (final (title, songs) in [('Tiny', '3 songs'), ('Wee', '4 songs')]) {
        final shortCard = tester.getRect(find.widgetWithText(AlbumCard, title));
        final shortCount = tester.getRect(find.text(songs));
        expect(shortCard.bottom - shortCount.bottom, lessThan(20), reason: '$title: no empty line');
      }
      // Let the cover loads finish before the test ends.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
