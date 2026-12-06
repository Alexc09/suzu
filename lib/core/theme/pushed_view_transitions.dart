import 'package:flutter/material.dart';

import '../widgets/side_insets_guard.dart';
import 'app_motion.dart';

/// "Push a view" from spec §1.7: the new view fades in and slides 56 dp in from the right on the
/// Standard spring. Under "Remove animations" it is a plain fade. Set as the theme's page
/// transition, so every `MaterialPageRoute` inside the shell looks the same.
///
/// Every page also gets its [SideInsetsGuard] here, not around the whole navigator, so the dim
/// layer of sheets and menus still covers the strip at the side in landscape (review R2-F05).
class PushedViewTransitionsBuilder extends PageTransitionsBuilder {
  const PushedViewTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    child = SideInsetsGuard(child: child);
    // The view underneath fades out quickly while the new one fades in a little later, so the
    // two never show through each other (prototype: out 90 ms, in 210 ms after 60 ms).
    final fadeOutUnderneath = ReverseAnimation(
      CurvedAnimation(parent: secondaryAnimation, curve: const Interval(0, 0.3)),
    );
    final fade = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.2, 0.9, curve: Curves.easeOut),
    );
    child = FadeTransition(opacity: fadeOutUnderneath, child: child);
    if (AppMotion.isReduced(context)) {
      return FadeTransition(opacity: fade, child: child);
    }
    final textDirection = Directionality.of(context);
    final slideFrom = textDirection == TextDirection.rtl
        ? -AppMotion.pushSlide
        : AppMotion.pushSlide;
    final slide = CurvedAnimation(
      parent: animation,
      curve: AppMotion.standard.curve,
      reverseCurve: Curves.easeIn,
    );
    return AnimatedBuilder(
      animation: slide,
      builder: (context, child) =>
          Transform.translate(offset: Offset(slideFrom * (1 - slide.value), 0), child: child),
      child: FadeTransition(opacity: fade, child: child),
    );
  }
}
