import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/theme/app_motion.dart';

/// The one clock of the town's small movements. It stands still while another page covers this one,
/// while the app is in the back, while [isRunning] is false and under "Remove animations".
class MapClock extends StatefulWidget {
  const MapClock({super.key, this.isRunning = true, required this.builder});

  final bool isRunning;

  final Widget Function(BuildContext context, ValueListenable<Duration> time) builder;

  @override
  State<MapClock> createState() => _MapClockState();
}

class _MapClockState extends State<MapClock> {
  // A timer, not a Ticker: a Ticker draws a frame on every screen refresh, up to 120 a second. The
  // time counts steps, so the town goes on where it stopped.
  final ValueNotifier<Duration> _time = ValueNotifier(Duration.zero);
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _startOrStop());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startOrStop();
  }

  @override
  void didUpdateWidget(MapClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    _startOrStop();
  }

  void _startOrStop() {
    final shouldRun =
        widget.isRunning &&
        !AppMotion.isReduced(context) &&
        TickerMode.valuesOf(context).enabled &&
        SchedulerBinding.instance.framesEnabled;
    if (shouldRun) {
      _timer ??= Timer.periodic(AppMotion.mapFrame, (_) => _time.value += AppMotion.mapFrame);
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _timer?.cancel();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _time);
}
