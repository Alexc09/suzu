import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_motion.dart';

/// Three bars that bounce in the row of the song that plays (spec §1.7). Static under
/// "Remove animations"; the ticker stops when the row is off-screen (TickerMode).
class PlayingIndicator extends StatefulWidget {
  const PlayingIndicator({super.key, required this.color, this.isAnimating = true});

  final Color color;

  /// False while paused: the bars stand still.
  final bool isAnimating;

  static const double size = 18;

  @override
  State<PlayingIndicator> createState() => _PlayingIndicatorState();
}

class _PlayingIndicatorState extends State<PlayingIndicator> with SingleTickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: AppMotion.playingIndicator,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(PlayingIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    final shouldRun = widget.isAnimating && !AppMotion.isReduced(context);
    if (shouldRun && !_bounce.isAnimating) {
      _bounce.repeat(reverse: true);
    } else if (!shouldRun && _bounce.isAnimating) {
      _bounce.stop();
    }
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: PlayingIndicator.size,
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _BarsPainter(progress: _bounce, color: widget.color),
      ),
    ),
  );
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({required this.progress, required this.color}) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;

  static const _barCount = 3;
  static const _phaseOffsets = [0.0, 0.45, 0.8];
  static const _minHeightFraction = 0.3;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final barWidth = size.width / (_barCount * 2 - 1);
    for (var i = 0; i < _barCount; i++) {
      final wave = (math.sin((progress.value + _phaseOffsets[i]) * math.pi) + 1) / 2;
      final height = size.height * (_minHeightFraction + (1 - _minHeightFraction) * wave);
      final left = i * barWidth * 2;
      canvas.drawRRect(
        RRect.fromLTRBR(
          left,
          size.height - height,
          left + barWidth,
          size.height,
          Radius.circular(barWidth / 2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter oldDelegate) => oldDelegate.color != color;
}
