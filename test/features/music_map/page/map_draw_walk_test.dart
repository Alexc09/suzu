import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/draw/walk_draw_bar.dart';
import 'package:music_player/features/music_map/draw/walk_drawing_painter.dart';
import 'package:music_player/features/music_map/map_visit_request.dart';
import 'package:music_player/features/music_map/page/map_inside.dart';
import 'package:music_player/features/music_map/page/music_map_page.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';
import 'package:music_player/features/music_map/walk/map_walk_card.dart';

import '../../../core/ui_test_kit.dart';
import '../town/town_test_kit.dart';
import 'map_draw_kit.dart';
import 'map_visit_kit.dart';

const _jazz = MapKind('Jazz');
const _pop = MapKind('Pop');

bool _hasNumbers(WidgetTester tester) =>
    painterOf<TownSignsPainter>(tester).signs.any((sign) => sign.isOnWalk);

void main() {
  setUpAll(loadAppFonts);

  final map = madeUpMap(madeUpCounts);
  final bar = find.byType(WalkDrawBar).hitTestable();
  final warning = find.text(mapL10n.mapDrawTooFewStops).hitTestable();

  testWidgets('a line numbers its stops, and lifting the finger makes the walk', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show(disableAnimations: false);
    final town = tester.getRect(find.byType(TownView));
    await startDrawing(page);
    expect(tester.getRect(find.byType(TownView)), town);
    final finger = await tester.startGesture(middleOf(tester, _jazz));
    await finger.moveTo(middleOf(tester, _pop));
    await tester.pump();
    expect(_hasNumbers(tester), isTrue);
    final scene = painterOf<TownPainter>(tester).scene;
    final stops = painterOf<WalkDrawingPainter>(tester).drawing.stopsIn(scene);
    expect((stops.first, stops.last), (_jazz, _pop));
    await finger.up();
    await page.settle();
    final card = tester.widget<MapWalkCard>(find.byType(MapWalkCard).hitTestable());
    expect(card.walk.stops.map((stop) => stop.kind), stops);
    expect(bar, findsNothing);
  });

  testWidgets('one stop warns and drawing goes on; a cancelled touch does not warn', (
    tester,
  ) async {
    final page = VisitedMap(tester, map);
    await page.show();
    await startDrawing(page);
    await tester.tapAt(middleOf(tester, _jazz));
    await page.settle();
    expect(warning, findsOneWidget);
    expect(_hasNumbers(tester), isFalse);

    final finger = await tester.startGesture(middleOf(tester, _jazz));
    await finger.moveTo(middleOf(tester, _pop));
    await finger.cancel();
    await page.settle();
    expect(warning, findsNothing);
    expect(_hasNumbers(tester), isFalse);
    expect(painterOf<WalkDrawingPainter>(tester).drawing.line, isNull);
    expect(bar, findsOneWidget);
    expect(find.byType(MapWalkCard), findsNothing);
  });

  testWidgets('a turned phone throws the line away', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show();
    await startDrawing(page);
    final finger = await tester.startGesture(middleOf(tester, _jazz));
    await finger.moveTo(middleOf(tester, _pop));
    await tester.pump();
    page.turn(const Size(800, 411));
    await page.settle();
    expect(_hasNumbers(tester), isFalse);
    await finger.up();
    await page.settle();
    expect(find.byType(MapWalkCard), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Back, Cancel and "Choose from a list" leave drawing', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show();
    await startDrawing(page);
    final finger = await tester.startGesture(middleOf(tester, _jazz));
    await page.back();
    await finger.up();
    await page.settle();
    expect(find.byType(MusicMapPage), findsOneWidget);
    expect(bar, findsNothing);
    for (final button in [mapL10n.mapWalkCancel, mapL10n.mapDrawChooseFromList]) {
      await startDrawing(page);
      await tester.tap(find.text(button));
      await page.settle();
      expect(bar, findsNothing);
    }
    expect(page.taps, ['choose']);
  });

  testWidgets('the button at the top starts and stops drawing, and says so', (tester) async {
    final semantics = tester.ensureSemantics();
    final page = VisitedMap(tester, map);
    await page.show();
    final button = find.semantics.byLabel(mapL10n.mapWalkButton);
    expect(button, isSemantics(isButton: true, hasToggledState: true, isToggled: false));
    await startDrawing(page);
    expect(bar, findsOneWidget);
    expect(button, isSemantics(isButton: true, hasToggledState: true, isToggled: true));
    await tester.tap(find.byTooltip(mapL10n.mapWalkButton));
    await page.settle();
    expect(bar, findsNothing);
    expect(button, isSemantics(isToggled: false));
    semantics.dispose();
  });

  testWidgets('the button is there only when there are two neighbourhoods', (tester) async {
    final page = VisitedMap(tester, madeUpMap(const [5]));
    await page.show();
    expect(find.byTooltip(mapL10n.mapWalkButton), findsNothing);
    await page.change(madeUpMap(const [5, 1]));
    expect(find.byTooltip(mapL10n.mapWalkButton), findsOneWidget);
  });

  testWidgets('from inside a neighbourhood the button leads back to the town and draws', (
    tester,
  ) async {
    final page = VisitedMap(tester, map);
    await page.show(disableAnimations: false);
    await tester.tapAt(middleOf(tester, _jazz));
    await page.settle();
    expect(find.byType(MapInside), findsOneWidget);
    await startDrawing(page);
    expect(find.byType(MapInside), findsNothing);
    expect(bar, findsOneWidget);
    final finger = await tester.startGesture(middleOf(tester, _jazz));
    await finger.moveTo(middleOf(tester, _pop));
    await finger.up();
    await page.settle();
    expect(find.byType(MapWalkCard).hitTestable(), findsOneWidget);
  });

  testWidgets('"Playing from" leads to its neighbourhood and ends drawing', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show();
    await startDrawing(page);
    ProviderScope.containerOf(
      tester.element(find.byType(MusicMapPage)),
    ).read(mapVisitRequestProvider.notifier).request(_pop.name);
    await page.settle();
    expect(find.byType(MapInside), findsOneWidget);
    expect(bar, findsNothing);
    await page.back();
    await page.settle();
    expect(find.byType(MapInside), findsNothing);
    expect(bar, findsNothing);
  });

  testWidgets('a new walk can be drawn over the one that shows', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show();
    final card = find.byType(MapWalkCard).hitTestable();
    for (final (from, to) in const [(_jazz, _pop), (_pop, _jazz)]) {
      await startDrawing(page);
      expect(card, findsNothing);
      final finger = await tester.startGesture(middleOf(tester, from));
      await finger.moveTo(middleOf(tester, to));
      await finger.up();
      await page.settle();
      expect(tester.widget<MapWalkCard>(card).walk.stops.first.kind, from);
    }
    await startDrawing(page);
    await page.back();
    await page.settle();
    expect(tester.widget<MapWalkCard>(card).walk.stops.first.kind, _pop);
  });

  testWidgets('a tall town scrolls while the finger is at its edge, and the bar stays', (
    tester,
  ) async {
    final page = VisitedMap(tester, fullTowns().first);
    await page.show(size: const Size(360, 760));
    final view = find.byType(Scrollable).first;
    final scroll = tester.state<ScrollableState>(view).position;
    final end = scroll.maxScrollExtent;
    expect(end, greaterThan(100));
    scroll.jumpTo(end);
    await startDrawing(page);
    expect(scroll.pixels, closeTo(end, 1));
    final barPlace = tester.getRect(find.byType(WalkDrawBar));

    final finger = await tester.startGesture(Offset(180, barPlace.top - 120));
    await finger.moveBy(const Offset(0, -60));
    await tester.pump();
    expect(scroll.pixels, closeTo(end, 1), reason: 'the page does not get the touch');
    final edge = Offset(180, tester.getRect(view).top + 4);
    await finger.moveTo(edge);
    await page.settle(const Duration(seconds: 6));
    expect(scroll.pixels, 0);
    final newest = painterOf<WalkDrawingPainter>(tester).drawing.line!.points.last;
    expect((tester.getTopLeft(find.byType(TownView)) + newest - edge).distance, lessThan(4));
    expect(tester.getRect(find.byType(WalkDrawBar)), barPlace);
    expect(find.text(mapL10n.mapWalkCancel).hitTestable(), findsOneWidget);
    await finger.cancel();
  });
}
