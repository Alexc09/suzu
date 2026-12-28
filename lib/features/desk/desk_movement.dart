import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/app_motion.dart';
import 'desk_scene.dart';

/// Goes from 0 to 1 over [period], again and again, in [stepsPerSecond] steps. It stands still
/// where it is while not [isMoving] and while the app is in the background, and goes on from there.
///
/// A timer, not a Ticker: a Ticker asks for a frame at every screen refresh, up to 120 a second,
/// on a page that stays open for hours.
class DeskSteps extends StatefulWidget {
  const DeskSteps({
    super.key,
    required this.isMoving,
    required this.period,
    required this.stepsPerSecond,
    required this.builder,
  });

  final bool isMoving;
  final Duration period;
  final int stepsPerSecond;

  /// Called once per change of the scene, not per step: listen to [share] as low as possible.
  final Widget Function(BuildContext context, ValueListenable<double> share) builder;

  @override
  State<DeskSteps> createState() => _DeskStepsState();
}

class _DeskStepsState extends State<DeskSteps> {
  final _share = ValueNotifier<double>(0);
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _startOrStop());
    _startOrStop();
  }

  @override
  void didUpdateWidget(DeskSteps oldWidget) {
    super.didUpdateWidget(oldWidget);
    _startOrStop();
  }

  void _startOrStop() {
    // In the background no frame is built, so no new [isMoving] arrives, and a timer, unlike a
    // Ticker, would go on.
    if (!widget.isMoving || !SchedulerBinding.instance.framesEnabled) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    final step = Duration(microseconds: Duration.microsecondsPerSecond ~/ widget.stepsPerSecond);
    _timer ??= Timer.periodic(step, (_) {
      _share.value = (_share.value + step.inMicroseconds / widget.period.inMicroseconds) % 1;
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _timer?.cancel();
    _share.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _share);
}

/// Turns [child], a picture as large as the room, by [share] of a full turn, clockwise.
///
/// It only paints again. A builder would cost more: inside the stage's LayoutBuilder every widget
/// that builds makes the whole stage lay out and paint again.
class DeskTurning extends StatelessWidget {
  const DeskTurning({super.key, required this.share, this.pivot, required this.child});

  final ValueListenable<double> share;

  /// What stays in its place; the middle when null.
  final Offset? pivot;

  final Widget child;

  @override
  Widget build(BuildContext context) => Flow(
    clipBehavior: Clip.none,
    delegate: _TurningDelegate(share: share, pivot: pivot),
    children: [child],
  );
}

class _TurningDelegate extends FlowDelegate {
  _TurningDelegate({required this.share, required this.pivot}) : super(repaint: share);

  final ValueListenable<double> share;
  final Offset? pivot;

  @override
  void paintChildren(FlowPaintingContext context) {
    final fixed = pivot ?? context.size.center(Offset.zero);
    context.paintChild(
      0,
      transform: Matrix4.identity()
        ..translateByDouble(fixed.dx, fixed.dy, 0, 1)
        ..rotateZ(share.value * 2 * math.pi)
        ..translateByDouble(-fixed.dx, -fixed.dy, 0, 1),
    );
  }

  @override
  bool shouldRepaint(_TurningDelegate oldDelegate) =>
      oldDelegate.share != share || oldDelegate.pivot != pivot;
}

/// A value of the song, such as the place of an arm or a needle. While the song plays it follows
/// in the small steps of the position; when the song jumps, stops or starts it glides there.
/// Under a finger that drags the song along it is there at once.
class DeskGlide extends StatefulWidget {
  const DeskGlide({
    super.key,
    required this.data,
    required this.valueOf,
    this.duration = const Duration(seconds: 1),
    this.curve = Curves.linear,
    this.glidesWhenLetGo = false,
    required this.builder,
  });

  final DeskSceneData data;

  /// May use the progress and whether the song plays.
  final double Function(DeskSceneData data) valueOf;

  final Duration duration;
  final Curve curve;

  /// For a part that has another place while it is held, such as an arm that lies beside the record.
  final bool glidesWhenLetGo;

  /// Called once per change of the scene, not per step: listen to [value] as low as possible.
  final Widget Function(BuildContext context, ValueListenable<double> value) builder;

  @override
  State<DeskGlide> createState() => _DeskGlideState();
}

class _DeskGlideState extends State<DeskGlide> with SingleTickerProviderStateMixin {
  /// The page tells the position about once a second; more than this is a jump in the song.
  static const _longestStep = Duration(seconds: 3);

  late final AnimationController _glide;
  late final ValueNotifier<double> _value;
  late double _glideFrom;
  late double _glideTo;
  late DeskProgress _lastProgress;
  bool _isReduced = false;

  double get _wanted => widget.valueOf(widget.data);

  /// While playing without movement (covered, a small picture) it is simply where it belongs.
  bool get _canGlide => !_isReduced && (widget.data.isMoving || !widget.data.isPlaying);

  @override
  void initState() {
    super.initState();
    _glide = AnimationController(vsync: this, duration: widget.duration)..addListener(_followGlide);
    _glideFrom = _glideTo = _wanted;
    _value = ValueNotifier(_wanted);
    _lastProgress = widget.data.progress.value;
    widget.data.progress.addListener(_followSong);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isReduced = AppMotion.isReduced(context);
  }

  @override
  void didUpdateWidget(DeskGlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.progress != widget.data.progress) {
      oldWidget.data.progress.removeListener(_followSong);
      widget.data.progress.addListener(_followSong);
      _followSong();
    }
    if (oldWidget.data.isPlaying != widget.data.isPlaying) _moveTo(_wanted, glides: true);
  }

  void _followSong() {
    final now = widget.data.progress.value;
    final step = now.position - _lastProgress.position;
    final hasJumped = step.isNegative || step > _longestStep || now.length != _lastProgress.length;
    final isLetGo = _lastProgress.isHeld && !now.isHeld;
    final glidesBack = isLetGo && widget.glidesWhenLetGo;
    _lastProgress = now;
    if (now.isHeld || (isLetGo && !glidesBack)) {
      _glide.stop();
      _value.value = _glideTo = _wanted;
    } else {
      _moveTo(_wanted, glides: hasJumped || glidesBack);
    }
  }

  void _moveTo(double value, {required bool glides}) {
    if (value == _glideTo) return;
    _glideTo = value;
    if (glides && _canGlide) {
      _glideFrom = _value.value;
      _glide.forward(from: 0);
    } else if (!_glide.isAnimating || !_canGlide) {
      _glide.stop();
      _value.value = value;
    }
    // Otherwise the glide that runs ends at the new place.
  }

  void _followGlide() {
    final share = widget.curve.transform(_glide.value);
    _value.value = _glideFrom + (_glideTo - _glideFrom) * share;
  }

  @override
  void dispose() {
    widget.data.progress.removeListener(_followSong);
    _glide.dispose();
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _value);
}
