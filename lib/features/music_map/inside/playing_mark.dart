import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/theme/app_motion.dart';
import 'inside_motion.dart';
import 'inside_song.dart';

/// The warm light behind the song playing. It swells and fades slowly; while dragged it stands
/// still, half swollen.
class GlowPainter extends CustomPainter {
  GlowPainter({
    required this.motion,
    required this.color,
    required this.isMoving,
    required this.isDragged,
  }) : super(repaint: isMoving && !isDragged ? motion : null);

  final InsideMotion motion;
  final Color color;
  final bool isMoving;
  final bool isDragged;

  static const _seconds = 2.8;
  static const _reach = 6.0;
  static const _moreReach = 4.0;
  static const _sigma = 9.0;
  static const _moreSigma = 4.0;
  static const _opacity = 0.7;
  static const _lessOpacity = 0.2;

  @override
  void paint(Canvas canvas, Size size) {
    final swell = switch ((isDragged, isMoving)) {
      (true, _) => 0.5,
      (_, true) => (1 - math.cos(motion.seconds / _seconds * 2 * math.pi)) / 2,
      _ => 0.0,
    };
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width / 2 + _reach + _moreReach * swell,
      Paint()
        ..color = color.withValues(alpha: color.a * (_opacity - _lessOpacity * swell))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, _sigma + _moreSigma * swell),
    );
  }

  @override
  bool shouldRepaint(GlowPainter old) =>
      old.motion != motion ||
      old.color != color ||
      old.isMoving != isMoving ||
      old.isDragged != isDragged;
}

/// The small mark at the lower right of the song playing: three bars on a round badge.
class PlayingMarkPainter extends CustomPainter {
  PlayingMarkPainter({
    required this.motion,
    required this.colors,
    required this.edge,
    required this.isMoving,
  }) : super(repaint: isMoving ? motion : null);

  final InsideMotion motion;
  final InsideColors colors;

  /// The colour of the thin line round the badge.
  final Color edge;
  final bool isMoving;

  static const double size = 22;
  static const double past = 3;
  static const _edgeWidth = 2.0;
  static const _barHeights = [10.0, 7.0, 9.0];
  static const _barStarts = [0.0, 1 / 3, 2 / 3];
  static const _barWidth = 3.0;
  static const _barStep = 5.0;
  static const _barsBottom = 6.0;
  static const _lowest = 0.35;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    canvas
      ..drawCircle(centre, size.width / 2 + _edgeWidth, Paint()..color = edge)
      ..drawCircle(centre, size.width / 2, Paint()..color = colors.lit);
    final bar = Paint()..color = colors.onLit;
    final period = AppMotion.playingIndicator.inMilliseconds / Duration.millisecondsPerSecond;
    for (final (i, full) in _barHeights.indexed) {
      final wave = isMoving
          ? (1 + math.cos((motion.seconds / period + _barStarts[i]) * math.pi)) / 2
          : 1.0;
      final height = full * (_lowest + (1 - _lowest) * wave);
      final left = centre.dx + (i - 1) * _barStep - _barWidth / 2;
      final bottom = size.height - _barsBottom;
      canvas.drawRRect(
        RRect.fromLTRBR(
          left,
          bottom - height,
          left + _barWidth,
          bottom,
          const Radius.circular(_barWidth / 2),
        ),
        bar,
      );
    }
  }

  @override
  bool shouldRepaint(PlayingMarkPainter old) =>
      old.motion != motion || old.colors != colors || old.edge != edge || old.isMoving != isMoving;
}
