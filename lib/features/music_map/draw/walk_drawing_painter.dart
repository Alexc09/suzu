import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../../../core/theme/map_colors.dart';
import '../layout/walk_line.dart';
import '../town/town_walk.dart';
import 'walk_drawing.dart';

const _tipRadius = 7.0;
const _tipOpacity = 0.3;
const _tipEdgeWidth = 2.0;

/// An arrow points the way the finger went this many points before and after it.
const _arrowReach = 3;

/// The finger's own line, as the footpath of a walk: dots, an arrow halfway between each two stops,
/// and a ring at the finger. Follows [drawing] by itself.
class WalkDrawingPainter extends CustomPainter {
  const WalkDrawingPainter({required this.drawing, required this.colors}) : super(repaint: drawing);

  final WalkDrawing drawing;
  final MapColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final line = drawing.line;
    if (line == null || line.points.isEmpty) return;
    final points = line.points;
    paintWalkLine(
      canvas,
      colors,
      under: Path()..addPolygon(points, false),
      dots: dotsAlong(points),
      arrows: _arrows(line),
    );
    canvas
      ..drawCircle(
        points.last,
        _tipRadius,
        Paint()..color = colors.walk.withValues(alpha: _tipOpacity),
      )
      ..drawCircle(
        points.last,
        _tipRadius,
        Paint()
          ..color = colors.walk
          ..style = PaintingStyle.stroke
          ..strokeWidth = _tipEdgeWidth,
      );
  }

  static Path _arrows(WalkLine line) {
    final (:points, :starts) = (points: line.points, starts: line.stopStarts);
    final arrows = Path();
    for (var i = 1; i < starts.length; i++) {
      final (from, to) = (starts[i - 1], starts[i]);
      final middle = (from + to) ~/ 2;
      final way =
          points[math.min(to, middle + _arrowReach)] - points[math.max(from, middle - _arrowReach)];
      if (way != Offset.zero) addWalkArrow(arrows, points[middle], way.direction);
    }
    return arrows;
  }

  @override
  bool shouldRepaint(WalkDrawingPainter oldDelegate) =>
      oldDelegate.drawing != drawing || oldDelegate.colors != colors;
}

/// Points every [walkDotStep] along the line through [points], from its first point on.
List<Offset> dotsAlong(List<Offset> points) {
  final dots = <Offset>[if (points.isNotEmpty) points.first];
  // How far the next dot is from the start of the piece.
  var next = walkDotStep;
  for (var i = 1; i < points.length; i++) {
    final from = points[i - 1];
    final way = points[i] - from;
    final length = way.distance;
    for (; next <= length; next += walkDotStep) {
      dots.add(from + way * (next / length));
    }
    next -= length;
  }
  return dots;
}
