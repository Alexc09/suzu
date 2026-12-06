import 'package:flutter/material.dart';

/// Runs the time an Undo stays up and calls [onTimeout] at the end. It waits while a finger is
/// on it or keyboard / screen-reader focus is inside it (design tonal-select.js `pause`).
/// With a screen reader on (`accessibleNavigation`) it does not run out, as Flutter's own
/// snackbars don't, so TalkBack users can reach the Undo button.
/// [builder] gets the time used so far, 0 → 1, for a timer ring.
class UndoCountdown extends StatefulWidget {
  const UndoCountdown({
    super.key,
    required this.duration,
    required this.onTimeout,
    required this.builder,
  });

  final Duration duration;
  final VoidCallback onTimeout;
  final Widget Function(BuildContext context, Animation<double> elapsed) builder;

  @override
  State<UndoCountdown> createState() => _UndoCountdownState();
}

class _UndoCountdownState extends State<UndoCountdown> with SingleTickerProviderStateMixin {
  late final AnimationController _elapsed = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..addStatusListener(_onStatus);

  int _pointersDown = 0;
  bool _hasFocus = false;
  bool _isScreenReaderOn = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isScreenReaderOn = MediaQuery.accessibleNavigationOf(context);
    _updateRunning();
  }

  @override
  void dispose() {
    _elapsed.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) widget.onTimeout();
  }

  void _updateRunning() {
    final isHeld = _pointersDown > 0 || _hasFocus || _isScreenReaderOn;
    if (isHeld) {
      _elapsed.stop();
    } else if (!_elapsed.isCompleted && !_elapsed.isAnimating) {
      _elapsed.forward();
    }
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
