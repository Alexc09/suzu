import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_motion.dart';

/// Looking ahead by hand, the same in every style: while the song plays the view goes back to it by
/// itself, paused it stays until Now, a tap on a chord, or play.
///
/// A place is a number the style picks: pixels in the strip and the table, cards in the row.
class LookAhead {
  LookAhead({
    required TickerProvider vsync,
    required this.isPlaying,
    required this.nowPlace,
    required this.lastPlace,
    required this.isMotionReduced,
  }) : _carry = AnimationController.unbounded(vsync: vsync),
       _wayBack = AnimationController(vsync: vsync, duration: AppMotion.chordsGoBack) {
    _carry.addListener(_onCarry);
    _wayBack
      ..addListener(_onWayBack)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _place.value = null;
      });
    isPlaying.addListener(_waitToGoBack);
  }

  final ValueListenable<bool> isPlaying;

  /// Where the song is. The view stands there while [place] is null.
  final ValueGetter<double> nowPlace;
  final ValueGetter<double> lastPlace;
  final ValueGetter<bool> isMotionReduced;

  final AnimationController _carry;
  final AnimationController _wayBack;
  final ValueNotifier<double?> _place = ValueNotifier(null);
  double _wayBackFrom = 0;
  Timer? _timer;
  bool _isHeld = false;

  /// Where the user looks; null while the view follows the song.
  ValueListenable<double?> get place => _place;

  /// What the view shows.
  double get shownPlace => _place.value ?? nowPlace();
  bool get isGoingBack => _wayBack.isAnimating;

  void dispose() {
    isPlaying.removeListener(_waitToGoBack);
    _timer?.cancel();
    _carry.dispose();
    _wayBack.dispose();
    _place.dispose();
  }

  /// Starts at a place where the user was already looking.
  void startAt(double place) {
    _place.value = place;
    _waitToGoBack();
  }

  /// The finger takes the view.
  void hold() {
    final from = shownPlace;
    _stop();
    _isHeld = true;
    _place.value = from;
  }

  void moveTo(double place) => _place.value = place.clamp(0, lastPlace());

  /// The finger lets go. A [flick] carries the view on.
  void release({Simulation? flick}) {
    _isHeld = false;
    if (flick != null) _carry.animateWith(flick);
    _waitToGoBack();
  }

  /// The finger lets go between two places: the view moves on to [target].
  void releaseTo(double target, {required Duration duration, required Curve curve}) {
    if (isMotionReduced()) {
      moveTo(target);
    } else {
      _carry
        ..value = shownPlace
        ..animateTo(target, duration: duration, curve: curve);
    }
    release();
  }

  /// The song moves on meanwhile, so the way back ends where it is then.
  void goBack() {
    _wayBackFrom = shownPlace;
    _stop();
    if (isMotionReduced()) {
      _place.value = null;
    } else {
      _place.value = _wayBackFrom;
      _wayBack.forward(from: 0);
    }
  }

  void _stop() {
    _timer?.cancel();
    _carry.stop();
    _wayBack.stop();
    _isHeld = false;
  }

  void _onCarry() => moveTo(_carry.value);

  void _onWayBack() {
    if (!_wayBack.isAnimating) return;
    final share = Curves.easeOutCubic.transform(_wayBack.value);
    _place.value = _wayBackFrom + (nowPlace() - _wayBackFrom) * share;
  }

  void _waitToGoBack() {
    _timer?.cancel();
    if (_place.value == null || _isHeld || isGoingBack || !isPlaying.value) return;
    _timer = Timer(AppMotion.chordsLookAhead, goBack);
  }
}
