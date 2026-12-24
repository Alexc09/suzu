import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/app_motion.dart';

/// Three bars that bounce in the row of the song that plays (spec §1.7). Static under
/// "Remove animations"; they stop when the row is off-screen (TickerMode) or the app is hidden.
class PlayingIndicator extends StatefulWidget {
  const PlayingIndicator({super.key, required this.color, this.isAnimating = true});

  final Color color;

  /// False while paused: the bars stand still.
  final bool isAnimating;

  static const double size = 18;

  @override
  State<PlayingIndicator> createState() => _PlayingIndicatorState();
}

class _PlayingIndicatorState extends State<PlayingIndicator> {
  // A timer, not a Ticker: a Ticker asks for a frame on every screen refresh (120 a second on
  // many phones), which kept the Queue page busy while music played. The timer repaints only
  // these bars, a few dozen times a second.
  final ValueNotifier<double> _bounce = ValueNotifier(0);

  /// Time the bars have moved, counted in steps (not a stopwatch), so tests see the same motion.
  int _elapsedMs = 0;
  Timer? _timer;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _syncAnimation());
  }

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
    // TickerMode is off when the page is covered by another, so hidden bars stop too.
    // Behind another app or with the screen off nothing is drawn, and a timer, unlike a Ticker,
    // would go on.
    final shouldRun =
        widget.isAnimating &&
        !AppMotion.isReduced(context) &&
        TickerMode.valuesOf(context).enabled &&
        SchedulerBinding.instance.framesEnabled;
    if (shouldRun && _timer == null) {
      _timer = Timer.periodic(AppMotion.playingIndicatorFrame, (_) => _step());
    } else if (!shouldRun && _timer != null) {
      _timer!.cancel();
      _timer = null;
    }
  }

  /// Up over one period, then back down, like `repeat(reverse: true)`.
  void _step() {
    final periodMs = AppMotion.playingIndicator.inMilliseconds;
    _elapsedMs = (_elapsedMs + AppMotion.playingIndicatorFrame.inMilliseconds) % (2 * periodMs);
    final phase = _elapsedMs / periodMs;
    _bounce.value = phase <= 1 ? phase : 2 - phase;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _timer?.cancel();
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

  final ValueListenable<double> progress;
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
