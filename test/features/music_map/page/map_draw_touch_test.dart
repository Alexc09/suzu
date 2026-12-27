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

  testWidgets('a finger that joins a line of two stops does nothing', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show();
    await startDrawing(page);
    final first = await tester.startGesture(middleOf(tester, _jazz), pointer: 11);
    await first.moveTo(middleOf(tester, _pop));
    await tester.pump();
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

  for (final textScale in const [1.0, 2.0]) {
    testWidgets('two fingers bring every neighbourhood clear of all bars, text x$textScale', (
      tester,
    ) async {
      final page = VisitedMap(tester, fullTowns().first);
      await page.show(size: const Size(360, 760), textScale: textScale);
      await startDrawing(page);
      expect(find.text(mapL10n.mapDrawScrollHint).hitTestable(), findsOneWidget);
      expect(find.text(mapL10n.mapDrawHint).hitTestable(), findsNothing);
      final view = tester.getRect(find.byType(Scrollable).first);
      final barTop = tester.getRect(find.byType(WalkDrawBar)).top;
      expect(tester.getRect(find.byType(WalkDrawBar)).bottom, lessThan(view.bottom - shellBars));

      Future<void> scrollBy(double way) async {
        final middle = (view.top + barTop) / 2;
        final one = await tester.startGesture(Offset(120, middle), pointer: 21);
        await one.moveBy(const Offset(2, 2));
        expect(_line(tester), isNotNull);
        final two = await tester.startGesture(Offset(240, middle), pointer: 22);
        await tester.pump();
        expect(_line(tester), isNull);
        for (final finger in [one, two]) {
          await finger.moveBy(Offset(0, way));
        }
        await tester.pump();
        expect(_line(tester), isNull);
        await one.up();
        await two.up();
        await page.settle();
        expect(card, findsNothing);
        expect(find.text(mapL10n.mapDrawTooFewStops).hitTestable(), findsNothing);
      }

      Rect patch(MapKind kind) {
        final place = painterOf<TownPainter>(
          tester,
        ).scene.neighbourhoods.firstWhere((n) => n.kind == kind).place;
        return Rect.fromCenter(
          center: middleOf(tester, kind),
          width: place.radius * 2,
          height: place.radiusY * 2,
        );
      }

      Iterable<Rect> places() => [
        for (final n in painterOf<TownPainter>(tester).scene.neighbourhoods) patch(n.kind),
        for (final sign in painterOf<TownSignsPainter>(tester).signs)
          sign.board.shift(tester.getTopLeft(find.byType(TownView))),
      ];

      final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      expect(places().any((place) => place.bottom > barTop), isTrue, reason: 'a part is covered');
      await scrollBy(-100);
      expect(scroll.pixels, closeTo(100, 1), reason: 'the page follows the fingers');
      await scrollBy(-3000);
      expect(places().every((place) => place.bottom <= barTop), isTrue);
      expect(tester.getRect(find.byType(WalkDrawBar)).top, barTop);
      await scrollBy(3000);
      expect(places().every((place) => place.top >= view.top), isTrue);

      // One finger draws again.
      final free = [
        for (final n in painterOf<TownPainter>(tester).scene.neighbourhoods)
          if (middleOf(tester, n.kind) case final middle when middle.dy < barTop - 60) middle,
      ];
      final finger = await tester.startGesture(free.first);
      await drawOver(tester, finger, free.take(3).toList());
      await finger.up();
      await page.settle();
      expect(card, findsOneWidget);
    });
  }

  testWidgets('the finger left after scrolling draws nothing until it is lifted', (tester) async {
    final page = VisitedMap(tester, map);
    await page.show();
    await startDrawing(page);
    expect(find.text(mapL10n.mapDrawHint).hitTestable(), findsOneWidget);
    final one = await tester.startGesture(middleOf(tester, _jazz), pointer: 31);
    final two = await tester.startGesture(middleOf(tester, _pop), pointer: 32);
    await two.up();
    await one.moveTo(middleOf(tester, _rock));
    await tester.pump();
    expect(_line(tester), isNull);
    expect(painterOf<TownSignsPainter>(tester).signs.any((sign) => sign.isOnWalk), isFalse);
    await one.up();
    await page.settle();
    expect(card, findsNothing);
    expect(bar, findsOneWidget);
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
