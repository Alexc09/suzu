import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../glass/glass_values.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// How every message with Undo shows the time left: the one place for it. The user picked
/// "Fills up" (design §2 "Undo card after a delete", 2026-12-10): a light wash of the theme
/// colour fills the card from left to right over the time, behind its words, covers and Undo.
/// When it is full, the card goes. Drawing only: nothing here is announced.
class UndoCountdownLook extends StatelessWidget {
  const UndoCountdownLook({
    super.key,
    required this.elapsed,
    required this.duration,
    this.cardRadius,
    required this.child,
  });

  /// 0 → 1 as the time runs out ([UndoCountdown]).
  final Animation<double> elapsed;
  final Duration duration;

  /// The corners of what it fills; null for the floating card's.
  final double? cardRadius;

  /// The card's content.
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: UndoFillPainter(
      elapsed: elapsed,
      seconds: duration.inSeconds,
      isStepped: AppMotion.isReduced(context),
      color: context.colors.primary.withValues(alpha: UndoFillPainter.opacity),
      cardRadius: cardRadius ?? GlassKind.undoCard.radius,
    ),
    child: child,
  );
}

/// "Fills up": a wash of [color] from the card's left edge to a straight front edge, clipped to
/// the card's corners (a clip, not a stretched shape, so the front edge is never rounded).
/// Under "Remove animations" it grows once a second, without gliding.
class UndoFillPainter extends CustomPainter {
  UndoFillPainter({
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

  /// The wash is primary at 18%.
  static const double opacity = 0.18;

  /// The share of the card's width filled after [elapsedFraction] of the time. Stepped: one more
  /// step at the end of each whole second.
  static double filledFraction(
    double elapsedFraction, {
    required int seconds,
    required bool isStepped,
  }) {
    final used = elapsedFraction.clamp(0.0, 1.0);
    if (!isStepped) return used;
    final steps = math.max(1, seconds);
    return (used * steps).floor() / steps;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final filled = filledFraction(elapsed.value, seconds: seconds, isStepped: isStepped);
    if (filled <= 0) return;
    final card = Offset.zero & size;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(card, Radius.circular(cardRadius)))
      ..drawRect(Rect.fromLTWH(0, 0, size.width * filled, size.height), Paint()..color = color)
      ..restore();
  }

  @override
  bool shouldRepaint(UndoFillPainter oldDelegate) =>
      oldDelegate.elapsed != elapsed ||
      oldDelegate.isStepped != isStepped ||
      oldDelegate.color != color ||
      oldDelegate.seconds != seconds ||
      oldDelegate.cardRadius != cardRadius;
}
