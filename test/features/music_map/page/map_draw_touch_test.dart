import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/draw/walk_draw_bar.dart';
import 'package:music_player/features/music_map/draw/walk_drawing_painter.dart';
import 'package:music_player/features/music_map/layout/walk_line.dart';
import 'package:music_player/features/music_map/page/map_cards.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';
import 'package:music_player/features/music_map/town/town_walk.dart';
import 'package:music_player/features/music_map/walk/map_walk_card.dart';

import '../../../core/ui_test_kit.dart';
import '../town/town_test_kit.dart';
import 'map_draw_kit.dart';
import 'map_visit_kit.dart';

const _jazz = MapKind('Jazz');
const _pop = MapKind('Pop');
const _rock = MapKind('Rock');

WalkLine? _line(WidgetTester tester) => painterOf<WalkDrawingPainter>(tester).drawing.line;

/// How often the layer with the painter [T] was painted.
int _paintings<T extends CustomPainter>(WidgetTester tester) {
  final painted = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is T);
  final layer = find.ancestor(of: painted, matching: find.byType(RepaintBoundary)).first;
  final boundary = tester.renderObject<RenderRepaintBoundary>(layer);
  return boundary.debugSymmetricPaintCount + boundary.debugAsymmetricPaintCount;
}

void main() {
  setUpAll(loadAppFonts);

  final map = madeUpMap(madeUpCounts);
  final bar = find.byType(WalkDrawBar).hitTestable();
  final card = find.byType(MapWalkCard).hitTestable();

  testWidgets('between two stops only the line is painted again', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show(disableAnimations: false);
    await startDrawing(page);
    final from = middleOf(tester, _jazz);
    final finger = await tester.startGesture(from);
    await tester.pump();
    final town = _paintings<TownPainter>(tester);
    final signs = _paintings<TownSignsPainter>(tester);
    final line = _paintings<WalkDrawingPainter>(tester);
    const moves = 5;
    for (var i = 1; i <= moves; i++) {
      await finger.moveTo(from + Offset(i * 4, 0));
      await tester.pump();
    }
    expect(_line(tester)!.stops, [_jazz]);
    expect(_paintings<WalkDrawingPainter>(tester), line + moves);
    expect(_paintings<TownPainter>(tester), town);
    expect(_paintings<TownSignsPainter>(tester), signs);
    await finger.cancel();
  });

  testWidgets('the arrows of the line lie under no sign', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show();
    await startDrawing(page);
    final middles = [for (final kind in map.songIdsByKind.keys) middleOf(tester, kind)];
    final finger = await tester.startGesture(middles.first);
    await drawOver(tester, finger, middles);
    final painter = painterOf<WalkDrawingPainter>(tester);
    final signs = painterOf<TownSignsPainter>(tester).signs;
    bool isCovered(WalkArrow arrow) => signs.any((sign) => sign.contains(arrow.middle));
    final line = painter.drawing.line!;
    final arrows = painter.arrowsOf(line);
    expect(arrows, isNotEmpty);
    expect(arrows.where(isCovered), isEmpty);
    // Without the signs some would be.
    final careless = WalkDrawingPainter(
      drawing: painter.drawing,
      signs: const [],
      colors: painter.colors,
    );
    expect(careless.arrowsOf(line).where(isCovered), isNotEmpty);
    await finger.cancel();
  });

  testWidgets('a second finger does nothing', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show();
    await startDrawing(page);
    final first = await tester.startGesture(middleOf(tester, _jazz), pointer: 11);
    final line = _line(tester)!;
    final points = [...line.points];
    final second = await tester.startGesture(middleOf(tester, _pop), pointer: 12);
    await second.moveTo(middleOf(tester, _rock));
    await second.up();
    await page.settle();
    expect(_line(tester), same(line));
    expect(line.points, points);
    expect(bar, findsOneWidget);
    await first.moveTo(middleOf(tester, _pop));
    await first.up();
    await page.settle();
    expect(card, findsOneWidget);
  });

  testWidgets('a touch that begins at a side of the town draws nothing', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show();
    await startDrawing(page);
    final town = tester.getRect(find.byType(TownView));
    final y = middleOf(tester, _jazz).dy;
    for (final (x, draws) in [
      (town.left + 13, false),
      (town.right - 13, false),
      (town.left + 15, true),
      (town.right - 15, true),
    ]) {
      final finger = await tester.startGesture(Offset(x, y));
      await finger.moveTo(middleOf(tester, _jazz));
      await tester.pump();
      expect(_line(tester), draws ? isNotNull : isNull, reason: '$x');
      await finger.cancel();
      await tester.pump();
    }
    final finger = await tester.startGesture(Offset(town.left + 13, y));
    await finger.moveTo(middleOf(tester, _jazz));
    await finger.moveTo(middleOf(tester, _pop));
    await finger.up();
    await page.settle();
    expect(card, findsNothing);
    expect(bar, findsOneWidget);
  });

  // Classical has no songs any more; in the second case Blues comes in its place.
  for (final (name, before, after) in [
    ('goes away', madeUpCounts, [0, ...madeUpCounts.skip(1)]),
    (
      'gives way to another',
      [madeUpCounts[0], 0, ...madeUpCounts.skip(2)],
      [0, ...madeUpCounts.skip(1)],
    ),
  ]) {
    testWidgets('a neighbourhood that $name ends the line, and a new one can be drawn', (
      tester,
    ) async {
      final page = VisitedMap(tester, madeUpMap(before));
      await page.show();
      await startDrawing(page);
      final finger = await tester.startGesture(middleOf(tester, _jazz));
      await finger.moveTo(middleOf(tester, _pop));
      await tester.pump();
      await page.change(madeUpMap(after));
      expect(_line(tester), isNull);
      expect(painterOf<TownSignsPainter>(tester).signs.any((sign) => sign.isOnWalk), isFalse);
      await finger.up();
      await page.settle();
      expect(card, findsNothing);
      expect(bar, findsOneWidget);
      final next = await tester.startGesture(middleOf(tester, _jazz));
      await next.moveTo(middleOf(tester, _pop));
      await next.up();
      await page.settle();
      expect(card, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('with one neighbourhood left, drawing ends', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show();
    await startDrawing(page);
    final finger = await tester.startGesture(middleOf(tester, _jazz));
    await page.change(madeUpMap(const [120]));
    await finger.up();
    await page.settle();
    expect(bar, findsNothing);
    expect(find.byType(MapTownBar).hitTestable(), findsOneWidget);
    expect(card, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a screen reader hears the way without drawing first, and no town', (tester) async {
    final semantics = tester.ensureSemantics();
    final page = VisitedMap(tester, map);
    await page.show();
    List<String> read() => [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        node.getSemanticsData().label,
    ];
    final aNeighbourhood = contains(endsWith('Visit it'));
    expect(read(), aNeighbourhood);
    await startDrawing(page);
    final whileDrawing = read();
    expect(whileDrawing, isNot(aNeighbourhood));
    final words = [mapL10n.mapDrawChooseFromList, mapL10n.mapDrawHint, mapL10n.mapWalkCancel];
    expect(whileDrawing.where(words.contains), words);
    expect(whileDrawing, isNot(contains(mapL10n.mapDrawTooFewStops)));
    await tester.tap(find.text(mapL10n.mapWalkCancel));
    await page.settle();
    expect(read(), aNeighbourhood);
    semantics.dispose();
  });
}
