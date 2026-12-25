import 'package:flutter/material.dart';

import '../theme/app_motion.dart';

/// How much of its time an Undo has used, 0 → 1. One message can be drawn more than once (every
/// page that covers the shell draws the message that shows, and a sheet hands its message on to the
/// page): they all read the time here, so the fill goes on from where it was.
class UndoTime {
  double used = 0;

  bool get isOver => used >= 1;
}

/// Gives a message's [UndoTime] to the [UndoCountdown] in it. `showFloatingMessage` puts it there.
class UndoTimeScope extends InheritedWidget {
  const UndoTimeScope({super.key, required this.time, required super.child});

  final UndoTime time;

  static UndoTime? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<UndoTimeScope>()?.time;

  @override
  bool updateShouldNotify(UndoTimeScope oldWidget) => time != oldWidget.time;
}

/// How long every Undo in the app stays: [AppMotion.deleteUndoCard], or longer for people who asked
/// their phone for more time to act. The app root puts it above all pages.
class UndoStay extends InheritedWidget {
  const UndoStay({super.key, required this.duration, required super.child});

  final Duration duration;

  static Duration of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UndoStay>()?.duration ?? AppMotion.deleteUndoCard;

  @override
  bool updateShouldNotify(UndoStay oldWidget) => duration != oldWidget.duration;
}

/// Runs the time an Undo stays up ([UndoStay]) and calls [onTimeout] at the end. It waits while a
/// finger is on it or keyboard / screen-reader focus is inside it (design tonal-select.js `pause`).
/// With a screen reader on (`accessibleNavigation`) it does not run out, as Flutter's own
/// snackbars don't, so TalkBack users can reach the Undo button.
/// Let go, it goes on from there with at least [AppMotion.undoLeftAfterHold] left.
/// Under another page it waits too, and goes on with what the message there has left.
/// [builder] gets the time used so far, 0 → 1, for [UndoCountdownLook].
class UndoCountdown extends StatefulWidget {
  const UndoCountdown({super.key, required this.onTimeout, required this.builder});

  final VoidCallback onTimeout;
  final Widget Function(BuildContext context, Animation<double> elapsed) builder;

  @override
  State<UndoCountdown> createState() => _UndoCountdownState();
}

class _UndoCountdownState extends State<UndoCountdown> with SingleTickerProviderStateMixin {
  late final AnimationController _elapsed =
      AnimationController(
          vsync: this,
          duration: UndoStay.of(context),
          value: _time.used,
          // With Android's animations off, Flutter would run the 5 s in a quarter of a second.
          animationBehavior: AnimationBehavior.preserve,
        )
        ..addListener(_keepTime)
        ..addStatusListener(_onStatus);

  late final UndoTime _time = UndoTimeScope.maybeOf(context) ?? UndoTime();

  int _pointersDown = 0;
  bool _wasHeld = false;
  bool _hasFocus = false;
  bool _isScreenReaderOn = false;
  bool _isCovered = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isCovered = !TickerMode.valuesOf(context).enabled;
    if (_isCovered && !isCovered && !_time.isOver) _elapsed.value = _time.used;
    _isCovered = isCovered;
    _isScreenReaderOn = MediaQuery.accessibleNavigationOf(context);
    _followStay();
    _updateRunning();
  }

  @override
  void dispose() {
    _elapsed.dispose();
    super.dispose();
  }

  void _keepTime() {
    if (!_isCovered) _time.used = _elapsed.value;
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) widget.onTimeout();
  }

  void _updateRunning() {
    if (_isCovered) {
      _elapsed.stop();
      return;
    }
    final isHeld = _pointersDown > 0 || _hasFocus || _isScreenReaderOn;
    if (isHeld) {
      _elapsed.stop();
      _wasHeld = true;
    } else if (!_elapsed.isCompleted && !_elapsed.isAnimating) {
      if (_wasHeld) _leaveAtLeastAfterHold();
      _elapsed.forward();
    }
  }

  /// The setting changed while this shows: the same share is used, and the rest takes the new time.
  void _followStay() {
    final stay = UndoStay.of(context);
    if (stay == _elapsed.duration) return;
    _elapsed
      ..stop()
      ..duration = stay;
  }

  void _leaveAtLeastAfterHold() {
    _wasHeld = false;
    final totalMs = _elapsed.duration!.inMilliseconds;
    if (totalMs <= 0) return;
    final latest = 1 - AppMotion.undoLeftAfterHold.inMilliseconds / totalMs;
    if (_elapsed.value > latest) _elapsed.value = latest.clamp(0.0, 1.0);
  }

  void _pointerUp() {
    if (_pointersDown > 0) _pointersDown--;
    _updateRunning();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) {
      _pointersDown++;
      _updateRunning();
    },
    onPointerUp: (_) => _pointerUp(),
    onPointerCancel: (_) => _pointerUp(),
    child: Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (hasFocus) {
        _hasFocus = hasFocus;
        _updateRunning();
      },
      child: widget.builder(context, _elapsed),
    ),
  );
}
