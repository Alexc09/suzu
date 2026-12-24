import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../../../core/theme/map_colors.dart';
import '../layout/walk_line.dart';
import '../town/town_signs.dart';
import '../town/town_walk.dart';
import 'walk_drawing.dart';

const _tipRadius = 7.0;
const _tipOpacity = 0.3;
const _tipEdgeWidth = 2.0;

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
    final arrows = Path();
    for (final arrow in arrowsOf(line)) {
      addWalkArrow(arrows, arrow);
    }
    paintWalkLine(
      canvas,
      colors,
      under: Path()..addPolygon(points, false),
      dots: pointsAlong(points, walkDotStep),
      arrows: arrows,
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

  /// One between each two stops of [line] where the signs leave room for it.
  @visibleForTesting
  List<WalkArrow> arrowsOf(WalkLine line) {
    final WalkLine(:points, :stopStarts) = line;
    final covered = coveredBySigns(signs);
    return [
      for (var i = 1; i < stopStarts.length; i++)
        ?arrowOn(points.sublist(stopStarts[i - 1], stopStarts[i] + 1), covered),
    ];
  }

  @override
  bool shouldRepaint(WalkDrawingPainter oldDelegate) =>
      oldDelegate.drawing != drawing ||
      !identical(oldDelegate.signs, signs) ||
      oldDelegate.colors != colors;
}
