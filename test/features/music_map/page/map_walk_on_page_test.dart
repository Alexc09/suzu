import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/page/map_cards.dart';
import 'package:music_player/features/music_map/page/music_map_page.dart';
import 'package:music_player/features/music_map/walk/map_walk_card.dart';
import 'package:music_player/features/music_map/walk/map_walk_view_model.dart';

import '../../../core/ui_test_kit.dart';
import '../town/town_test_kit.dart';
import 'map_visit_kit.dart';

/// Give a folder to look at the pictures: `--dart-define=MAP_PICTURES=<folder>`.
const _pictureFolder = String.fromEnvironment('MAP_PICTURES');

const _stops = [MapKind('Jazz'), MapKind('Folk, World, & Country'), MapKind('Rock')];

void main() {
  setUpAll(loadAppFonts);

  for (final (size, textScale, brightness) in [
    (const Size(411, 800), 1.0, Brightness.light),
    (const Size(411, 800), 1.0, Brightness.dark),
    (const Size(320, 560), 1.0, Brightness.light),
    (const Size(360, 640), 2.0, Brightness.light),
    (const Size(800, 360), 1.0, Brightness.light),
  ]) {
    final name = '${size.width.round()}x${size.height.round()}-x$textScale-${brightness.name}';
    testWidgets('the card of a new walk can be used at $name', (tester) async {
      final page = VisitedMap(tester, madeUpMap(madeUpCounts, notYet: 12));
      await page.show(size: size, textScale: textScale, brightness: brightness);
      ProviderScope.containerOf(
        tester.element(find.byType(MusicMapPage)),
      ).read(mapWalkProvider.notifier).start(_stops, madeUpMap(madeUpCounts));
      await page.settle();
      expect(tester.takeException(), isNull);
      if (_pictureFolder.isNotEmpty) await page.savePicture('$_pictureFolder/walk-$name.png');
      for (final button in [mapL10n.play, mapL10n.mapWalkSave]) {
        // Sideways the shell's bars leave too little height for the whole card: it scrolls.
        if (size.width > size.height) {
          await tester.ensureVisible(find.text(button));
          await page.settle();
        }
        final place = tester.getRect(find.text(button));
        expect(place.bottom, lessThan(size.height - shellBars), reason: '$button is in view');
        expect(find.text(button).hitTestable(), findsOneWidget);
      }
      expect(find.byType(MapTownBar).hitTestable(), findsNothing);
      final clear = find.byTooltip(mapL10n.mapWalkClear);
      await tester.ensureVisible(clear);
      await page.settle();
      await tester.tap(clear.hitTestable());
      await page.settle();
      expect(find.byType(MapWalkCard), findsNothing);
      expect(find.text(mapL10n.mapWalkCleared), findsOneWidget);
    });
  }
}
