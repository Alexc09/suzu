import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Follows the levels of the sound ([DeskSceneData.levels]) for the bars of a scene: up at once,
/// slowly down. Listens, and so has the sound measured, only while [isMoving].
class DeskLevels extends StatefulWidget {
  const DeskLevels({
    super.key,
    required this.levels,
    required this.isMoving,
    required this.builder,
  });

  final Stream<List<double>>? levels;
  final bool isMoving;

  /// Called once per change of the scene, not per value: listen to [heights] as low as possible. It
  /// is null until the first levels have come, and stays so on a platform without them.
  final Widget Function(BuildContext context, ValueListenable<List<double>?> heights) builder;

  @override
  State<DeskLevels> createState() => _DeskLevelsState();
}

class _DeskLevelsState extends State<DeskLevels> {
  /// From full to empty in 0.3 seconds, at 20 values a second.
  static const double _fallPerValue = 1 / (0.3 * 20);

  final _heights = ValueNotifier<List<double>?>(null);
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<List<double>>? _following;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _startOrStop());
    _startOrStop();
  }

  @override
  void didUpdateWidget(DeskLevels oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.levels != widget.levels) _stop();
    _startOrStop();
  }

  void _startOrStop() {
    // In the background no frame is built, so no new [isMoving] arrives.
    if (widget.isMoving && SchedulerBinding.instance.framesEnabled) {
      _following ??= widget.levels?.listen(_follow);
    } else {
      _stop();
    }
  }

  void _stop() {
    _following?.cancel();
    _following = null;
  }

  void _follow(List<double> levels) {
    final last = _heights.value;
    _heights.value = [
      for (final (band, level) in levels.indexed)
        last == null ? level : math.max(level, last[band] - _fallPerValue),
    ];
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _stop();
    _heights.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _heights);
}
