import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/oklch.dart';

/// The tape on both reels: what the left one loses the right one gets.
class CassetteTapePainter extends CustomPainter {
  CassetteTapePainter({required this.share, required this.reelInset}) : super(repaint: share);

  static const double _empty = 38;
  static const double _full = 90;

  /// CSS sizes the gradient to the corner of the reel's square.
  static const double _gradientReach = math.sqrt2;

  final ValueListenable<double> share;
  final double reelInset;

  double get leftDiameter => _full - (_full - _empty) * share.value;
  double get rightDiameter => _empty + (_full - _empty) * share.value;

  @override
  void paint(Canvas canvas, Size size) {
    _paintReel(canvas, Offset(reelInset, size.height / 2), leftDiameter / 2);
    _paintReel(canvas, Offset(size.width - reelInset, size.height / 2), rightDiameter / 2);
  }

  void _paintReel(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(center, radius + 1, Paint()..color = Colors.black.withValues(alpha: 0.5));
    final inner = oklch(0.26, 0.03, 45);
    final outer = oklch(0.2, 0.025, 40);
    final reach = Rect.fromCircle(center: center, radius: radius * _gradientReach);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [inner, inner, outer, outer],
          stops: const [0, 0.55, 0.56, 1],
        ).createShader(reach),
    );
  }

  @override
  bool shouldRepaint(CassetteTapePainter oldDelegate) =>
      oldDelegate.share != share || oldDelegate.reelInset != reelInset;
}

/// The two toothed hubs, which turn together.
class CassetteHubsPainter extends CustomPainter {
  CassetteHubsPainter({required this.turn, required this.wound, required this.reelInset})
    : super(repaint: Listenable.merge([turn, wound]));

  static const double _hole = 7.25;
  static const double _radius = 18;
  static const int _teeth = 6;
  static const double _toothAngle = 18 * math.pi / 180;

  final ValueListenable<double> turn;

  /// Added by winding; backwards when less than 0.
  final ValueListenable<double> wound;

  final double reelInset;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _radius - _hole;
    for (final x in [reelInset, size.width - reelInset]) {
      final middle = Rect.fromCircle(
        center: Offset(x, size.height / 2),
        radius: (_radius + _hole) / 2,
      );
      canvas.drawOval(middle, ring..color = oklch(0.3, 0, 0));
      ring.color = oklch(0.84, 0.005, 250);
      for (var tooth = 0; tooth < _teeth; tooth++) {
        final start = (turn.value + wound.value + tooth / _teeth) * 2 * math.pi - math.pi / 2;
        canvas.drawArc(middle, start, _toothAngle, false, ring);
      }
    }
  }

  @override
  bool shouldRepaint(CassetteHubsPainter oldDelegate) =>
      oldDelegate.turn != turn || oldDelegate.wound != wound || oldDelegate.reelInset != reelInset;
}
