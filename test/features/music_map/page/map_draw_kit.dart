import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';

import 'map_visit_kit.dart';

T painterOf<T extends CustomPainter>(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((paint) => paint.painter)
    .whereType<T>()
    .single;

/// Where the middle of [kind] is on the screen.
Offset middleOf(WidgetTester tester, MapKind kind) =>
    tester.getTopLeft(find.byType(TownView)) +
    painterOf<TownPainter>(
      tester,
    ).scene.neighbourhoods.firstWhere((n) => n.kind == kind).place.centre;

Future<void> startDrawing(VisitedMap page) async {
  final button = find.text(mapL10n.mapWalkButton);
  await page.tester.ensureVisible(button);
  await page.settle();
  await page.tester.tap(button);
  await page.settle();
}

/// Moves [finger] along straight ways over [points], in small steps as a real finger.
Future<void> drawOver(WidgetTester tester, TestGesture finger, List<Offset> points) async {
  const step = 6.0;
  for (var i = 1; i < points.length; i++) {
    final way = points[i] - points[i - 1];
    final steps = (way.distance / step).ceil();
    for (var n = 1; n <= steps; n++) {
      await finger.moveTo(points[i - 1] + way * (n / steps));
    }
  }
  await tester.pump();
}
