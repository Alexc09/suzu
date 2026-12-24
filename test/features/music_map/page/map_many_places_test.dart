import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/map_colors.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/inside/inside_view.dart';
import 'package:music_player/features/music_map/page/map_cards.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';
import 'package:music_player/features/music_map/town/town_scene.dart';
import 'package:music_player/features/music_map/walk/map_walk_card.dart';
import 'package:music_player/features/music_map/walk/map_walk_view_model.dart';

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
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      expect(scroll.maxScrollExtent, grows ? greaterThan(0) : 0);

      // The bar at the end can be reached.
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pump();
      expect(tester.getRect(find.byType(MapTownBar)).bottom, lessThan(size.height - shellBars));
    });
  }

  for (final places in const [5, 24]) {
    testWidgets('a new song or a walk moves nothing in a town with $places places', (tester) async {
      final kinds = _places24.take(places).toList();
      final map = _mapOf(kinds);
      final page = VisitedMap(tester, map);
      await page.show(size: const Size(360, 760));
      TownScene scene() => tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((paint) => paint.painter)
          .whereType<TownPainter>()
          .single
          .scene;
      final (before, size) = (scene(), tester.getSize(find.byType(TownView)));
      void expectSame() {
        expect(scene(), same(before));
        expect(tester.getSize(find.byType(TownView)), size);
      }

      final bigger = MusicMap(
        songIdsByKind: {
          ...map.songIdsByKind,
          kinds[1]: [...map.songIdsOf(kinds[1]), 99999],
        },
        notYetSongIds: const [],
        mixSongIds: const [],
      );
      await page.change(bigger);
      expectSame();

      final walk = ProviderScope.containerOf(
        tester.element(find.byType(TownView)),
      ).read(mapWalkProvider.notifier);
      expect(walk.start(kinds.take(4).toList(), bigger), isTrue);
      await page.settle();
      expect(find.byType(MapWalkCard), findsOneWidget);
      expectSame();
      walk.clear();
      await page.settle();
      expect(find.byType(MapWalkCard), findsNothing);
      expectSame();
    });
  }

  testWidgets('in a town higher than the page a patch glides to where its songs are', (
    tester,
  ) async {
    final page = VisitedMap(tester, _mapOf(_places24));
    await page.show(size: const Size(360, 760));
    final drawing = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is TownPainter,
      skipOffstage: false,
    );
    final scene = (tester.widget<CustomPaint>(drawing).painter! as TownPainter).scene;
    final lowest = scene.neighbourhoods.reduce(
      (a, b) => a.place.centre.dy > b.place.centre.dy ? a : b,
    );
    Offset middle() => tester.renderObject<RenderBox>(drawing).localToGlobal(lowest.place.centre);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    scroll.jumpTo(scroll.maxScrollExtent);
    await tester.pump();
    await tester.tapAt(middle() - Offset(0, lowest.place.radiusY * 0.6));
    await page.settle();
    expect(
      (middle() - tester.getCenter(find.byType(InsideView))).distance,
      lessThan(20),
      reason: 'the bars under the two differ a little in height',
    );
  });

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
