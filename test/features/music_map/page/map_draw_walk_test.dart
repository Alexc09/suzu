import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/draw/walk_draw_bar.dart';
import 'package:music_player/features/music_map/draw/walk_drawing_painter.dart';
import 'package:music_player/features/music_map/page/music_map_page.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';
import 'package:music_player/features/music_map/walk/map_walk_card.dart';

import '../../../core/ui_test_kit.dart';
import '../town/town_test_kit.dart';
import 'map_visit_kit.dart';

const _jazz = MapKind('Jazz');
const _pop = MapKind('Pop');

T _painter<T extends CustomPainter>(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((paint) => paint.painter)
    .whereType<T>()
    .single;

/// Where the middle of [kind] is on the screen.
Offset _middleOf(WidgetTester tester, MapKind kind) =>
    tester.getTopLeft(find.byType(TownView)) +
    _painter<TownPainter>(
      tester,
    ).scene.neighbourhoods.firstWhere((n) => n.kind == kind).place.centre;

bool _hasNumbers(WidgetTester tester) =>
    _painter<TownSignsPainter>(tester).signs.any((sign) => sign.isOnWalk);

Future<void> _startDrawing(VisitedMap page) async {
  await page.tester.ensureVisible(find.text(mapL10n.mapWalkButton));
  await page.settle();
  await page.tester.tap(find.text(mapL10n.mapWalkButton));
  await page.settle();
}

void main() {
  setUpAll(loadAppFonts);

  final map = madeUpMap(madeUpCounts);
  final bar = find.byType(WalkDrawBar).hitTestable();
  final warning = find.text(mapL10n.mapDrawTooFewStops).hitTestable();

  testWidgets('a line numbers its stops, and lifting the finger makes the walk', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show(disableAnimations: false);
    final town = tester.getRect(find.byType(TownView));
    await _startDrawing(page);
    expect(tester.getRect(find.byType(TownView)), town);
    final finger = await tester.startGesture(_middleOf(tester, _jazz));
    await finger.moveTo(_middleOf(tester, _pop));
    await tester.pump();
    expect(_hasNumbers(tester), isTrue);
    final scene = _painter<TownPainter>(tester).scene;
    final stops = _painter<WalkDrawingPainter>(tester).drawing.stopsIn(scene);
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
    await _startDrawing(page);
    await tester.tapAt(_middleOf(tester, _jazz));
    await page.settle();
    expect(warning, findsOneWidget);
    expect(_hasNumbers(tester), isFalse);

    final finger = await tester.startGesture(_middleOf(tester, _jazz));
    await finger.moveTo(_middleOf(tester, _pop));
    await finger.cancel();
    await page.settle();
    expect(warning, findsNothing);
    expect(_hasNumbers(tester), isFalse);
    expect(_painter<WalkDrawingPainter>(tester).drawing.line, isNull);
    expect(bar, findsOneWidget);
    expect(find.byType(MapWalkCard), findsNothing);
  });

  testWidgets('a turned phone throws the line away', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show();
    await _startDrawing(page);
    final finger = await tester.startGesture(_middleOf(tester, _jazz));
    await finger.moveTo(_middleOf(tester, _pop));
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
    await _startDrawing(page);
    final finger = await tester.startGesture(_middleOf(tester, _jazz));
    await page.back();
    await finger.up();
    await page.settle();
    expect(find.byType(MusicMapPage), findsOneWidget);
    expect(bar, findsNothing);
    for (final button in [mapL10n.mapWalkCancel, mapL10n.mapDrawChooseFromList]) {
      await _startDrawing(page);
      await tester.tap(find.text(button));
      await page.settle();
      expect(bar, findsNothing);
    }
    expect(page.taps, ['choose']);
  });

  testWidgets('a tall town scrolls while the finger is at its edge, and the bar stays', (
    tester,
  ) async {
    final page = VisitedMap(tester, fullTowns().first);
    await page.show(size: const Size(360, 760));
    await _startDrawing(page);
    final view = find.byType(Scrollable).first;
    final scroll = tester.state<ScrollableState>(view).position;
    final end = scroll.maxScrollExtent;
    expect(end, greaterThan(100));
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
    final newest = _painter<WalkDrawingPainter>(tester).drawing.line!.points.last;
    expect((tester.getTopLeft(find.byType(TownView)) + newest - edge).distance, lessThan(4));
    expect(tester.getRect(find.byType(WalkDrawBar)), barPlace);
    expect(find.text(mapL10n.mapWalkCancel).hitTestable(), findsOneWidget);
    await finger.cancel();
  });
}
