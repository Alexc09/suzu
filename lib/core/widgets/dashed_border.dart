import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

/// Paints a dashed rounded-rectangle border (unsure tag chips).
class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter({
    required this.color,
    required this.radius,
    this.strokeWidth = 1,
    this.dashLength = 4,
    this.gapLength = 3,
  });

  final Color color;
  final double radius;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final rect = Rect.fromLTWH(inset, inset, size.width - strokeWidth, size.height - strokeWidth);
    final maxRadius = rect.shortestSide / 2;
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius.clamp(0, maxRadius))));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    for (final PathMetric metric in outline.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += dashLength + gapLength) {
        canvas.drawPath(metric.extractPath(start, start + dashLength), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.radius != radius ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// A rounded border in dashes, stretched a little so that they close evenly: the line of "Add your
/// own sound" in EQ & FX and of the dashed action rows.
class DashedRoundedBorder extends RoundedRectangleBorder {
  const DashedRoundedBorder({super.side, super.borderRadius});

  static const double _dash = 4;
  static const double _gap = 3;

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final outline = Path()
      ..addRRect(borderRadius.resolve(textDirection).toRRect(rect).deflate(side.width / 2));
    final paint = side.toPaint();
    for (final metric in outline.computeMetrics()) {
      final count = math.max(1, (metric.length / (_dash + _gap)).round());
      final step = metric.length / count;
      final dash = step * _dash / (_dash + _gap);
      for (var i = 0; i < count; i++) {
        canvas.drawPath(metric.extractPath(i * step, i * step + dash), paint);
      }
    }
  }
}
