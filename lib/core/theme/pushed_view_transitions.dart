import 'package:flutter/material.dart';

import '../widgets/side_insets_guard.dart';
import 'app_motion.dart';

/// "Push a view" from spec §1.7: the new view fades in and slides 56 dp in from the right on the
/// Standard spring. Under "Remove animations" it is a plain fade. Set as the theme's page
/// transition, so every `MaterialPageRoute` inside the shell looks the same.
///
/// Every page also gets its [SideInsetsGuard] here, not around the whole navigator, so the dim
/// layer of sheets and menus still covers the strip at the side in landscape (review R2-F05). Only a
/// [KeepsOwnSideInsets] route goes without.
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
    return _PushedView(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      child: route is KeepsOwnSideInsets ? child : SideInsetsGuard(child: child),
    );
  }
}

/// A route whose page has a background for the whole screen, also beside the camera and behind the
/// navigation bar at the side: it keeps its words and buttons clear of them itself.
abstract interface class KeepsOwnSideInsets {}

/// Holds the page's curved animations. The builder above runs on every frame of the slide, and a
/// [CurvedAnimation] listens to the route's animation until it is disposed: made there, hundreds of
/// them stayed behind for every page opened.
class _PushedView extends StatefulWidget {
  const _PushedView({
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  @override
  State<_PushedView> createState() => _PushedViewState();
}

class _PushedViewState extends State<_PushedView> {
  // The view underneath fades out quickly while the new one fades in a little later, so the
  // two never show through each other (prototype: out 90 ms, in 210 ms after 60 ms).
  late CurvedAnimation _coveredByNext;
  late Animation<double> _fadeOutUnderneath;
  late CurvedAnimation _fade;

  /// A page closed while it still opens goes back along the curve it came on, from where it is;
  /// the reverse curve is for a page that had arrived.
  late CurvedAnimation _slide;

  @override
  void initState() {
    super.initState();
    _curveAnimation();
    _curveSecondaryAnimation();
  }

  @override
  void didUpdateWidget(_PushedView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      _disposeAnimation();
      _curveAnimation();
    }
    if (oldWidget.secondaryAnimation != widget.secondaryAnimation) {
      _coveredByNext.dispose();
      _curveSecondaryAnimation();
    }
  }

  void _curveAnimation() {
    _fade = CurvedAnimation(
      parent: widget.animation,
      curve: const Interval(0.2, 0.9, curve: Curves.easeOut),
    );
    _slide = CurvedAnimation(
      parent: widget.animation,
      curve: AppMotion.standard.curve,
      reverseCurve: Curves.easeIn,
    );
  }

  void _curveSecondaryAnimation() {
    _coveredByNext = CurvedAnimation(
      parent: widget.secondaryAnimation,
      curve: const Interval(0, 0.3),
    );
    _fadeOutUnderneath = ReverseAnimation(_coveredByNext);
  }

  void _disposeAnimation() {
    _fade.dispose();
    _slide.dispose();
  }

  @override
  void dispose() {
    _disposeAnimation();
    _coveredByNext.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = FadeTransition(opacity: _fadeOutUnderneath, child: widget.child);
    if (AppMotion.isReduced(context)) return FadeTransition(opacity: _fade, child: child);
    final slideFrom = Directionality.of(context) == TextDirection.rtl
        ? -AppMotion.pushSlide
        : AppMotion.pushSlide;
    return AnimatedBuilder(
      animation: _slide,
      builder: (context, child) =>
          Transform.translate(offset: Offset(slideFrom * (1 - _slide.value), 0), child: child),
      child: FadeTransition(opacity: _fade, child: child),
    );
  }
}
