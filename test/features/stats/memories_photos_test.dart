import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/features/stats/memories_photos.dart';
import 'package:music_player/features/stats/stats_cover.dart';
import 'package:music_player/features/stats/stats_seams.dart';
import 'package:music_player/features/stats/stats_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

const _queue = [
  StatsSong(id: 4, mediaStoreId: 104, title: 'Paper Kites', artist: 'Made-up Band', playCount: 11),
  StatsSong(id: 2, mediaStoreId: 102, title: 'Tin Garden', artist: 'Made-up Band', playCount: 3),
];

void main() {
  setUpAll(loadAppFonts);

  for (final variant in themeVariants) {
    testWidgets('the photo has the design\'s size and plays its list (${variant.name})', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final plays = <(List<int>, String, int)>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
            statsPlaySongsProvider.overrideWithValue(
              (ids, {required listName, startIndex = 0, source = ListSource.other}) =>
                  plays.add((ids, listName, startIndex)),
            ),
          ],
          child: themedApp(
            const Center(child: TopSongPhoto(queue: _queue, tiltDegrees: -2, roomWidth: 324)),
            brightness: variant.brightness,
            textScale: variant.textScale,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(TopSongPhoto)).width, 216);
      expect(tester.getSize(find.byType(StatsCover)), const Size(196, 196));
      expect(find.text('Played most · 11 times'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Play Paper Kites'));
      expect(plays.single.$1, [4, 2]);
      expect(plays.single.$2, 'Memories');
      expect(plays.single.$3, 0);
    });
  }
}
