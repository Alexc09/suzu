import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../../../core/theme/map_colors.dart';
import '../layout/walk_line.dart';
import '../town/town_signs.dart';
import '../town/town_walk.dart';
import 'walk_drawing.dart';

const _tipRadius = 7.0;
const _tipOpacity = 0.3;
const _tipEdgeWidth = 2.0;

/// The line is looked at every so many pixels for the place of an arrow.
const _arrowStep = 3.0;

/// A stretch between two signs with fewer steps than this has no room for an arrow.
const _fewestArrowSteps = 3;

/// An arrow points to where the line is this many steps further on: not back over a turn.
const _arrowReach = 2;

/// Half an arrow: this far around a sign none has its middle.
const _arrowRoom = 8.0;

/// The finger's own line, as the footpath of a walk: dots, an arrow between each two stops where no
/// sign covers it, and a ring at the finger. Follows [drawing] by itself.
class WalkDrawingPainter extends CustomPainter {
  const WalkDrawingPainter({required this.drawing, required this.signs, required this.colors})
    : super(repaint: drawing);

  final WalkDrawing drawing;

  /// They hang over the line.
  final List<TownSign> signs;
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
      dots: pointsAlong(points, walkDotStep),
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

  Path _arrows(WalkLine line) {
    final WalkLine(:points, :stopStarts) = line;
    final covered = [
      for (final sign in signs) ...[
        sign.board.inflate(_arrowRoom),
        ?sign.numbersBoard?.inflate(_arrowRoom),
      ],
    ];
    final arrows = Path();
    for (var i = 1; i < stopStarts.length; i++) {
      final arrow = arrowOn(points.sublist(stopStarts[i - 1], stopStarts[i] + 1), covered);
      if (arrow != null) addWalkArrow(arrows, arrow.middle, arrow.direction);
    }
    return arrows;
  }

  @override
  bool shouldRepaint(WalkDrawingPainter oldDelegate) =>
      oldDelegate.drawing != drawing ||
      !identical(oldDelegate.signs, signs) ||
      oldDelegate.colors != colors;
}

/// The arrow of the line through [points]: in the middle of its longest stretch outside [covered],
/// pointing the way the finger went. Null when there is no room for one.
({Offset middle, double direction})? arrowOn(List<Offset> points, List<Rect> covered) {
  final way = pointsAlong(points, _arrowStep);
  var (longestFrom, longest, from) = (0, 0, 0);
  for (final (i, point) in way.indexed) {
    if (covered.any((board) => board.contains(point))) {
      from = i + 1;
    } else if (i + 1 - from > longest) {
      (longestFrom, longest) = (from, i + 1 - from);
    }
  }
  if (longest < _fewestArrowSteps) return null;
  final middle = longestFrom + longest ~/ 2;
  final on = way[math.min(middle + _arrowReach, way.length - 1)] - way[middle];
  if (on == Offset.zero) return null;
  return (middle: way[middle], direction: on.direction);
}

/// Points every [step] along the line through [points], from its first point on.
List<Offset> pointsAlong(List<Offset> points, double step) {
  final along = <Offset>[if (points.isNotEmpty) points.first];
  // How far the next one is from the start of the piece.
  var next = step;
  for (var i = 1; i < points.length; i++) {
    final from = points[i - 1];
    final way = points[i] - from;
    final length = way.distance;
    for (; next <= length; next += step) {
      along.add(from + way * (next / length));
    }
    next -= length;
  }
  return along;
}
