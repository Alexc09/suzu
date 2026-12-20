import 'package:flutter/material.dart';

import '../../../core/theme/app_motion.dart';

/// A panel that opens in place grows from the top, at once under reduced motion.
class GrowOpen extends StatelessWidget {
  const GrowOpen({super.key, required this.child});

  final Widget child;

  static const double _startScale = 0.92;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: AppMotion.isReduced(context) ? 1 : 0, end: 1),
    duration: AppMotion.effectSettingsOpen,
    curve: AppMotion.effectChangeCurve,
    child: child,
    builder: (context, shown, child) => Opacity(
      opacity: shown,
      child: Transform(
        alignment: Alignment.topCenter,
        transform: Matrix4.diagonal3Values(1, _startScale + (1 - _startScale) * shown, 1),
        child: child,
      ),
    ),
  );
}
