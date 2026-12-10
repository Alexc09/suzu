import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../glass/glass_values.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// How the Undo cards after a delete show the time left: the one place for it. The user still
/// picks among the design's four ways (§2 "Undo card after a delete › Four ways to show the
/// time": Line round it, Fills up, Seconds, Five dots); until then this is version 1,
/// "Line round it". Drawing only: nothing here is announced.
class UndoCountdownLook extends StatelessWidget {
  const UndoCountdownLook({
    super.key,
    required this.elapsed,
    required this.duration,
    required this.child,
  });

  /// 0 → 1 as the time runs out ([UndoCountdown]).
  final Animation<double> elapsed;
  final Duration duration;

  /// The card's content.
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: UndoLinePainter(
      elapsed: elapsed,
      seconds: duration.inSeconds,
      isStepped: AppMotion.isReduced(context),
      color: context.colors.primary,
      cardRadius: GlassKind.undoCard.radius,
    ),
    child: child,
  );
}

/// "Line round it": a line of [strokeWidth] in primary with round ends, [inset] inside the card's
/// edge so it follows the card's corners. It starts at the top left where the corner ends and
/// draws clockwise; when it closes, the time is up. No track under it: the card's edge is the
/// track. Under "Remove animations" it grows once a second, without gliding.
class UndoLinePainter extends CustomPainter {
  UndoLinePainter({
    required this.elapsed,
    required this.seconds,
    required this.isStepped,
    required this.color,
    required this.cardRadius,
  }) : super(repaint: elapsed);

  final Animation<double> elapsed;

  /// The whole seconds of the time, for the steps.
  final int seconds;
  final bool isStepped;
  final Color color;
  final double cardRadius;

  static const double strokeWidth = 2;

  /// From the card's edge to the line's outer side.
  static const double inset = 1;

  /// The share of the line drawn after [elapsedFraction] of the time. Stepped: one more step at
  /// the end of each whole second.
  static double drawnFraction(
    double elapsedFraction, {
    required int seconds,
    required bool isStepped,
  }) {
    final used = elapsedFraction.clamp(0.0, 1.0);
    if (!isStepped) return used;
    final steps = math.max(1, seconds);
    return (used * steps).floor() / steps;
  }

  /// The line's path round a card of [size], from the top left where the corner ends, clockwise.
  static Path lineOf(Size size, double cardRadius) {
    const middle = inset + strokeWidth / 2;
    final rect = (Offset.zero & size).deflate(middle);
    final r = math.max(0.0, math.min(cardRadius - middle, rect.shortestSide / 2));
    Rect corner(double x, double y) => Rect.fromLTWH(x, y, 2 * r, 2 * r);
    return Path()
      ..moveTo(rect.left + r, rect.top)
      ..lineTo(rect.right - r, rect.top)
      ..arcTo(corner(rect.right - 2 * r, rect.top), -math.pi / 2, math.pi / 2, false)
      ..lineTo(rect.right, rect.bottom - r)
      ..arcTo(corner(rect.right - 2 * r, rect.bottom - 2 * r), 0, math.pi / 2, false)
      ..lineTo(rect.left + r, rect.bottom)
      ..arcTo(corner(rect.left, rect.bottom - 2 * r), math.pi / 2, math.pi / 2, false)
      ..lineTo(rect.left, rect.top + r)
      ..arcTo(corner(rect.left, rect.top), math.pi, math.pi / 2, false);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final drawn = drawnFraction(elapsed.value, seconds: seconds, isStepped: isStepped);
    if (drawn <= 0) return;
    final metric = lineOf(size, cardRadius).computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * drawn),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(UndoLinePainter oldDelegate) =>
      oldDelegate.elapsed != elapsed ||
      oldDelegate.isStepped != isStepped ||
      oldDelegate.color != color ||
      oldDelegate.seconds != seconds ||
      oldDelegate.cardRadius != cardRadius;
}
