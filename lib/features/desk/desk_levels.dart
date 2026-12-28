import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// The bars of a scene at one moment, from low to high, each 0 to 1.
@immutable
class DeskBars {
  const DeskBars._(this.heights, this.peaks, this._holds);

  DeskBars.empty(int count)
    : this._(List.filled(count, 0), List.filled(count, 0), List.filled(count, 0));

  /// Per [step]: a bar falls 1.2 of the room a second, a line 0.5, after it has stayed for 0.6 s.
  static const double _fall = 0.06;
  static const double _peakFall = 0.025;
  static const int _peakHold = 12;

  /// The time between two levels of the sound.
  static const Duration step = Duration(milliseconds: 50);

  final List<double> heights;

  /// Where the line above each bar is; never below the bar.
  final List<double> peaks;

  /// How many steps each line still stays.
  final List<int> _holds;

  bool get isEmpty => heights.every((height) => height == 0);

  /// One [step] later: up at once, slowly down.
  DeskBars follow(List<double> levels) {
    final newHeights = [
      for (final (bar, height) in heights.indexed) math.max(levels[bar], height - _fall),
    ];
    final newPeaks = [...peaks];
    final newHolds = [..._holds];
    for (final (bar, height) in newHeights.indexed) {
      if (height >= peaks[bar]) {
        newPeaks[bar] = height;
        newHolds[bar] = _peakHold;
      } else if (_holds[bar] > 0) {
        newHolds[bar]--;
      } else {
        newPeaks[bar] = math.max(height, peaks[bar] - _peakFall);
      }
    }
    return DeskBars._(newHeights, newPeaks, newHolds);
  }

  /// One [step] later without sound. The lines are gone.
  DeskBars sink() {
    final lower = [for (final height in heights) math.max(0.0, height - _fall)];
    return DeskBars._(lower, lower, List.filled(lower.length, 0));
  }
}

/// Follows the levels of the sound ([DeskSceneData.levels]) for the bars of a scene. Listens, and
/// so has the sound measured, only while [isMoving]. After a pause the bars sink for a moment.
class DeskLevels extends StatefulWidget {
  const DeskLevels({
    super.key,
    required this.levels,
    required this.isMoving,
    required this.isPlaying,
    required this.builder,
  });

  final Stream<List<double>>? levels;
  final bool isMoving;
  final bool isPlaying;

  /// Called once per change of the scene, not per value: listen to [bars] as low as possible. It is
  /// null until the first levels have come, and stays so on a platform without them.
  final Widget Function(BuildContext context, ValueListenable<DeskBars?> bars) builder;

  @override
  State<DeskLevels> createState() => _DeskLevelsState();
}

class _DeskLevelsState extends State<DeskLevels> {
  final _bars = ValueNotifier<DeskBars?>(null);
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<List<double>>? _following;
  Timer? _sinking;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _startOrStop());
    _startOrStop();
  }

  @override
  void didUpdateWidget(DeskLevels oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.levels != widget.levels) _stopFollowing();
    _startOrStop();
  }

  void _startOrStop() {
    // In the background no frame is built, so no new [isMoving] arrives.
    final isInFront = SchedulerBinding.instance.framesEnabled;
    if (widget.isMoving && isInFront) {
      _following ??= widget.levels?.listen(_follow);
    } else {
      _stopFollowing();
    }
    if (widget.isPlaying || !isInFront) {
      _stopSinking();
    } else if (_bars.value case final bars? when !bars.isEmpty) {
      _sinking ??= Timer.periodic(DeskBars.step, (_) => _sink());
    }
  }

  void _stopFollowing() {
    _following?.cancel();
    _following = null;
  }

  void _stopSinking() {
    _sinking?.cancel();
    _sinking = null;
  }

  void _follow(List<double> levels) =>
      _bars.value = (_bars.value ?? DeskBars.empty(levels.length)).follow(levels);

  void _sink() {
    final bars = _bars.value!.sink();
    _bars.value = bars;
    if (bars.isEmpty) _stopSinking();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _stopFollowing();
    _stopSinking();
    _bars.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _bars);
}
