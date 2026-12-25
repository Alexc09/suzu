import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_motion.dart';
import '../../platform/frame_rate_service.dart';
import '../../platform/providers.dart';

/// Wishes for the display's high rate while a page or sheet slides, on any navigator, and gives the
/// wish back when the last one has stopped. Without it a page closed with the Back key while music
/// plays starts to slide at the low rate Android rests at.
class SlideFrameRate {
  SlideFrameRate(this._service) {
    _lifecycle = AppLifecycleListener(onHide: _onHide);
  }

  final FrameRateService _service;
  late final AppLifecycleListener _lifecycle;
  final Set<TransitionRoute<dynamic>> _sliding = {};

  void onSlideStarted(TransitionRoute<dynamic> route) {
    if (!_isOnScreen) return;
    _sliding.add(route);
    // Also when it is wished for already: the wish ends by itself after a while.
    unawaited(_service.wishHighRate());
  }

  void onSlideEnded(TransitionRoute<dynamic> route) {
    if (_sliding.remove(route) && _sliding.isEmpty) unawaited(_service.giveRateBack());
  }

  /// A slide stands still while the app is in the background.
  void _onHide() {
    if (_sliding.isEmpty) return;
    _sliding.clear();
    unawaited(_service.giveRateBack());
  }

  static bool get _isOnScreen => switch (WidgetsBinding.instance.lifecycleState) {
    null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
    AppLifecycleState.hidden || AppLifecycleState.paused || AppLifecycleState.detached => false,
  };

  void dispose() {
    _lifecycle.dispose();
    _onHide();
  }
}

final slideFrameRateProvider = Provider<SlideFrameRate>((ref) {
  final frameRate = SlideFrameRate(ref.watch(frameRateServiceProvider));
  ref.onDispose(frameRate.dispose);
  return frameRate;
});

/// Tells [SlideFrameRate] when a route of its navigator starts and stops moving. One per navigator.
class SlideFrameRateObserver extends NavigatorObserver {
  SlideFrameRateObserver(this._frameRate);

  final SlideFrameRate _frameRate;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _follow(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) _follow(newRoute);
  }

  /// For the route's whole life, so that opening, closing and turning back half way all count.
  void _follow(Route<dynamic> route) {
    if (route is! TransitionRoute<dynamic>) return;
    final animation = route.animation;
    if (animation == null) return;
    void onStatus(AnimationStatus status) {
      // While it measures shared elements for a flight, Flutter hides a new page for one frame and
      // calls it complete. The slide's own status follows.
      if (route is ModalRoute<dynamic> && route.offstage) return;
      if (!status.isAnimating) {
        _frameRate.onSlideEnded(route);
      } else if (_isMotionWanted) {
        _frameRate.onSlideStarted(route);
      }
    }

    animation.addStatusListener(onStatus);
    // It moves already when the navigator tells about it.
    onStatus(animation.status);
    // A route that is removed or thrown away half way has no last status.
    unawaited(route.completed.whenComplete(() => _frameRate.onSlideEnded(route)));
  }

  bool get _isMotionWanted {
    final context = navigator?.context;
    return context != null && context.mounted && !AppMotion.isReduced(context);
  }
}

/// Kept while the app rebuilds, as a navigator's observers are compared one by one.
final rootSlideFrameRateObserverProvider = Provider<SlideFrameRateObserver>(
  (ref) => SlideFrameRateObserver(ref.watch(slideFrameRateProvider)),
);
