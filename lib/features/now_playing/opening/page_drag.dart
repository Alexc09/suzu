import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/theme/app_motion.dart';

/// Now playing pulled down by the finger. Let go early, it springs back.
class PageDrag {
  PageDrag({required TickerProvider vsync, required this.onChanged})
    : _offset = AnimationController.unbounded(vsync: vsync, value: 0);

  /// [isActive] changed: what is behind the page starts or stops to show.
  final VoidCallback onChanged;

  final AnimationController _offset;
  Animation<double> get animation => _offset;

  /// How far down the page is.
  double get offset => math.max(0, _offset.value);

  /// From the first move until the page is back in its place.
  bool get isActive => _isActive;
  bool _isActive = false;

  void _setActive(bool value) {
    if (value == _isActive) return;
    _isActive = value;
    onChanged();
  }

  void moveBy(double distance) {
    _offset.value = math.max(0, offset + distance);
    _setActive(true);
  }

  void springBack({required bool isReduced}) {
    if (isReduced || offset == 0) {
      _offset.value = 0;
      return _setActive(false);
    }
    _offset
        .animateTo(0, duration: AppMotion.standard.settleDuration, curve: AppMotion.standard.curve)
        .then((_) => _setActive(false));
  }

  void dispose() => _offset.dispose();
}
