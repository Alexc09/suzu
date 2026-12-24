import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/map_colors.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/inside/inside_view.dart';
import 'package:music_player/features/music_map/page/map_cards.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/music_map/town/town_height.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';

import '../../../core/ui_test_kit.dart';
import 'map_visit_kit.dart';

MusicMap _mapOf(List<MapKind> kinds) => MusicMap(
  songIdsByKind: {
    for (final (i, kind) in kinds.indexed) kind: [for (var n = 0; n < 20; n++) 100 * i + n],
  },
  notYetSongIds: const [],
  mixSongIds: const [],
);

final _places24 = [
  for (final genre in MapKind.genres) MapKind(genre),
  for (final style in const [
    'Pop---J-pop',
    'Pop---K-pop',
    'Pop---Ballad',
    'Rock---Shoegaze',
    'Rock---Indie Rock',
    'Jazz---Bossa Nova',
    'Jazz---Swing',
    'Electronic---House',
    'Electronic---Ambient',
    'Electronic---Trance',
  ])
    MapKind(style),
];

void main() {
  setUpAll(loadAppFonts);

  for (final (places, grows) in [(5, false), (24, true)]) {
    testWidgets('a town with $places places ${grows ? 'grows and scrolls' : 'stays one screen'}', (
      tester,
    ) async {
      const size = Size(360, 760);
      final page = VisitedMap(tester, _mapOf(_places24.take(places).toList()));
      await page.show(size: size);
      final town = tester.getSize(find.byType(TownView));
      expect(
        town.height,
        greaterThanOrEqualTo(leastTownHeight(places: places, width: town.width, growth: 0)),
      );
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      expect(scroll.maxScrollExtent, grows ? greaterThan(0) : 0);

      // The bar at the end can be reached.
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pump();
      expect(tester.getRect(find.byType(MapTownBar)).bottom, lessThan(size.height - shellBars));
    });
  }

  testWidgets('inside a style everything has the shade of its patch in the town', (tester) async {
    const jPop = MapKind('Pop---J-pop');
    const kPop = MapKind('Pop---K-pop');
    final page = VisitedMap(tester, _mapOf(const [MapKind('Pop'), jPop, kPop]));
    await page.show();
    final colors = MapColors.of(tester.element(find.byType(TownView)));
    final scene = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<TownPainter>()
        .single
        .scene;
    final place = scene.neighbourhoods.firstWhere((n) => n.kind == kPop).place;
    await tester.tapAt(
      tester.getTopLeft(find.byType(TownView)) + place.centre - Offset(0, place.radiusY * 0.6),
    );
    await page.settle();
    final own = colors.ofGenre('Pop', shade: 2);
    expect(own.base, isNot(colors.ofGenre('Pop', shade: 1).base));
    expect(tester.widget<InsideView>(find.byType(InsideView)).colors.ground, own.ground);
    expect(
      find.descendant(
        of: find.byType(MapInsideBar),
        matching: find.byWidgetPredicate(
          (w) => w is DecoratedBox && (w.decoration as BoxDecoration).color == own.base,
        ),
      ),
      findsOneWidget,
    );
  });
}
