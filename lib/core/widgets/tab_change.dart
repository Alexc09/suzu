import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_motion.dart';

/// Changing a bottom tab or a Library tab (design "Scale"): the old page fades and shrinks a
/// little, the new one fades in from slightly larger. Under reduced motion, a short fade.
abstract final class TabChangeMotion {
  static const Duration _leave = Duration(milliseconds: 200);
  static const Curve _leaveCurve = Cubic(0.4, 0, 0.6, 1);
  static const double _leaveScale = 0.97;

  static const Duration _enterDelay = Duration(milliseconds: 40);
  static const Duration _enter = Duration(milliseconds: 300);
  static const Curve _enterCurve = Cubic(0.2, 0.8, 0.2, 1);
  static const double _enterScale = 1.03;

  static const Duration _reducedLeave = Duration(milliseconds: 120);
  static const Duration _reducedEnter = Duration(milliseconds: 150);

  static Duration duration(BuildContext context) =>
      AppMotion.isReduced(context) ? _reducedEnter : _enterDelay + _enter;

  static double _share(Duration passed, Duration length) =>
      math.min(1, math.max(0, passed.inMicroseconds / length.inMicroseconds));
}

/// One of the two pages of a tab change. [animation] runs for [TabChangeMotion.duration]. Give it
/// a [child] as large as the screen, so it scales around the middle of what is on the screen.
class TabChangePage extends StatelessWidget {
  const TabChangePage({
    super.key,
    required this.animation,
    required this.isLeaving,
    this.alignment = Alignment.center,
    required this.child,
  });

  final Animation<double> animation;
  final bool isLeaving;
  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isReduced = AppMotion.isReduced(context);
    final duration = TabChangeMotion.duration(context);
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final passed = duration * animation.value;
        final double shown;
        final double scale;
        if (isLeaving) {
          final gone = isReduced
              ? TabChangeMotion._share(passed, TabChangeMotion._reducedLeave)
              : TabChangeMotion._leaveCurve.transform(
                  TabChangeMotion._share(passed, TabChangeMotion._leave),
                );
          shown = 1 - gone;
          scale = isReduced ? 1 : 1 + (TabChangeMotion._leaveScale - 1) * gone;
        } else {
          shown = isReduced
              ? animation.value
              : TabChangeMotion._enterCurve.transform(
                  TabChangeMotion._share(
                    passed - TabChangeMotion._enterDelay,
                    TabChangeMotion._enter,
                  ),
                );
          scale = isReduced
              ? 1
              : TabChangeMotion._enterScale + (1 - TabChangeMotion._enterScale) * shown;
        }
        return Opacity(
          opacity: shown,
          child: Transform.scale(scale: scale, alignment: alignment, child: child),
        );
      },
    );
  }
}
