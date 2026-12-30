import 'dart:async';

import 'package:flutter/material.dart';

import '../delete/undo_countdown.dart';
import '../glass/glass.dart';
import '../theme/app_motion.dart';

import 'keeps_its_room.dart';

/// The two kinds of message that float over a page, with how each comes and goes.
enum FloatingMessageKind {
  snackbar(
    glass: GlassKind.snackbar,
    rise: 24,
    smallestScale: 0.9,
    leaving: Duration(milliseconds: 160),
  ),
  undoCard(
    glass: GlassKind.timedUndo,
    rise: 16,
    smallestScale: 0.96,
    leaving: Duration(milliseconds: 200),
  );

  const FloatingMessageKind({
    required this.glass,
    required this.rise,
    required this.smallestScale,
    required this.leaving,
  });

  final GlassKind glass;

  /// How far below its place it starts and ends.
  final double rise;
  final double smallestScale;
  final Duration leaving;
}

/// Shows [content] on a piece of glass above the bars, in place of the message that shows now.
///
/// Glass must not fade (it would lose what is behind it), so a message moves and grows instead.
/// Under "Remove animations" it only comes and goes. An [UndoCountdown] in it goes on from [undoTime]
/// (a message that moves here from a sheet), or starts. [margin] is for a message that does not go
/// where the page puts its messages.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showFloatingMessage(
  ScaffoldMessengerState messenger, {
  required FloatingMessageKind kind,
  required Widget content,
  required Duration duration,
  bool persist = false,
  DismissDirection? dismissDirection,
  UndoTime? undoTime,
  EdgeInsets? margin,
}) {
  final shown = (messenger..removeCurrentSnackBar()).showSnackBar(
    SnackBar(
      content: MetaData(
        metaData: kind,
        behavior: HitTestBehavior.opaque,
        child: _MessageMotion(
          kind: kind,
          child: GlassPane(
            kind: kind.glass,
            child: UndoTimeScope(time: undoTime ?? UndoTime(), child: content),
          ),
        ),
      ),
      behavior: SnackBarBehavior.floating,
      margin: margin,
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      // The glass draws its shadow outside its edge.
      clipBehavior: Clip.none,
      duration: duration,
      persist: persist,
      dismissDirection: dismissDirection,
    ),
    snackBarAnimationStyle: AppMotion.isReduced(messenger.context)
        ? AnimationStyle.noAnimation
        : AnimationStyle(
            duration: Duration.zero,
            reverseDuration: kind.leaving * (1 / (1 - _MessageMotion.flutterFadeStart)),
          ),
  );
  _shownBy[messenger] = shown;
  unawaited(
    shown.closed.then((_) {
      if (_shownBy[messenger] == shown) _shownBy[messenger] = null;
    }),
  );
  return shown;
}

/// What each messenger shows now, which it does not tell itself.
final Expando<ScaffoldFeatureController<SnackBar, SnackBarClosedReason>> _shownBy = Expando();

/// Done once [messenger] shows no message. Flutter's own queue can't hold the next one: its messages
/// share one animation, and one that leaves at another speed ([FloatingMessageKind.leaving]) takes that
/// away from the first, which then never leaves.
Future<void> allMessagesGone(ScaffoldMessengerState messenger) async {
  for (var shown = _shownBy[messenger]; shown != null; shown = _shownBy[messenger]) {
    await shown.closed;
  }
}

class _MessageMotion extends StatefulWidget {
  const _MessageMotion({required this.kind, required this.child});

  final FloatingMessageKind kind;
  final Widget child;

  /// Flutter keeps a leaving snackbar whole until its animation, which runs from 1 to 0, gets
  /// here, then fades it. By then this motion is over.
  static const double flutterFadeStart = 0.6;

  @override
  State<_MessageMotion> createState() => _MessageMotionState();
}

class _MessageMotionState extends State<_MessageMotion> with SingleTickerProviderStateMixin {
  late final AnimationController _entering = AnimationController(
    vsync: this,
    duration: AppMotion.bouncy.settleDuration,
  );
  late final Animation<double> _entered = _entering.drive(
    CurveTween(curve: AppMotion.bouncy.curve),
  );

  /// Of the [SnackBar] around this: 1 while it shows, then down to 0.
  late Animation<double> _snackBar;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _snackBar =
        context.findAncestorWidgetOfExactType<SnackBar>()?.animation ?? kAlwaysCompleteAnimation;
    if (AppMotion.isReduced(context)) {
      _entering.value = 1;
    } else if (_entering.isDismissed) {
      _entering.forward();
    }
  }

  @override
  void dispose() {
    _entering.dispose();
    super.dispose();
  }

  /// 1 in its place, 0 gone.
  double get _shown {
    if (_snackBar.status != AnimationStatus.reverse) return _entered.value;
    const fadeStart = _MessageMotion.flutterFadeStart;
    final left = ((_snackBar.value - fadeStart) / (1 - fadeStart)).clamp(0.0, 1.0);
    return 1 - Curves.easeIn.transform(1 - left);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([_entering, _snackBar]),
    builder: (context, child) {
      final shown = _shown;
      final smallest = widget.kind.smallestScale;
      return KeepsItsRoom(
        isVisible: _snackBar.status != AnimationStatus.reverse || shown > 0,
        // Its button takes taps where it comes to rest, from the first frame: the part of a moving
        // message outside its place would take none, and a tap aimed at its place would miss it.
        child: Transform.translate(
          offset: Offset(0, widget.kind.rise * (1 - shown)),
          transformHitTests: false,
          child: Transform.scale(
            scale: smallest + (1 - smallest) * shown,
            transformHitTests: false,
            child: child,
          ),
        ),
      );
    },
    child: widget.child,
  );
}
