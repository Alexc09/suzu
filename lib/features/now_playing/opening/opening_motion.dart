import 'package:flutter/animation.dart';

import '../../../core/theme/app_motion.dart';

/// How far each part of Now playing is while the page opens and closes (design tonal-app.css
/// `.player`, `.np-bg`, `.np-content > *`). Closing starts from wherever the opening was.
class OpeningMotion {
  OpeningMotion({required this.animation, required this.isReduced});

  /// 0 to 1 while opening, and back to 0 while closing; time, without a curve.
  final Animation<double> animation;

  /// Under "Remove animations" the page only fades.
  final bool isReduced;

  static const double _partStep = 35;
  static const double _partFadeDelay = 80;
  static const double _partFade = 260;
  static const double _partRiseDelay = 60;
  static const double _partRise = 18;
  static const double _partFadeOut = 140;
  static const double _pageFade = 240;

  /// The quick actions come in last (`--i:6`).
  static const int _lastPart = 6;

  static final double _riseTime = _ms(AppMotion.standard.settleDuration);
  static final double _flightTime = _ms(AppMotion.flight.settleDuration);

  static double _ms(Duration duration) => duration.inMicroseconds / 1000;

  static Duration openingTime({required bool isReduced}) => isReduced
      ? AppMotion.reducedMotionFade
      : AppMotion.standard.settleDuration +
            Duration(milliseconds: (_partRiseDelay + _lastPart * _partStep).round());

  static Duration closingTime({required bool isReduced}) =>
      isReduced ? AppMotion.reducedMotionFade : AppMotion.flight.settleDuration;

  double? _closedFrom;

  /// Call just before [animation] starts to run back.
  void startClosing() => _closedFrom = animation.value;

  double get _openMs => (_closedFrom ?? animation.value) * _ms(openingTime(isReduced: isReduced));

  double get _closeMs {
    final from = _closedFrom;
    if (from == null) return 0;
    final done = from == 0 ? 1.0 : 1 - animation.value / from;
    return done * _ms(closingTime(isReduced: isReduced));
  }

  static double _at(Curve curve, double ms, double duration) =>
      curve.transform((ms / duration).clamp(0.0, 1.0));

  /// The whole page, with its background and its glass.
  double get pageOpacity => isReduced
      ? animation.value
      : _at(Curves.easeOut, _openMs, _pageFade) * (1 - _at(Curves.easeOut, _closeMs, _pageFade));

  /// Part [index] on its own (`--i`).
  double partOpacity(int index) => isReduced
      ? 1
      : _at(Curves.easeOut, _openMs - _partFadeDelay - index * _partStep, _partFade) *
            (1 - _at(Curves.ease, _closeMs, _partFadeOut));

  /// How far part [index] is below its place.
  double partOffset(int index) {
    if (isReduced) return 0;
    final ms = _openMs - _partRiseDelay - index * _partStep;
    return _partRise * (1 - _at(AppMotion.standard.curve, ms, _riseTime));
  }

  double get _flightMs => _closedFrom == null ? _openMs : _closeMs;

  /// The cover's way, on the flight spring; a little past 1 before it rests.
  double get flightProgress => _at(AppMotion.flight.curve, _flightMs, _flightTime);

  bool get isFlightOver => _flightMs >= _flightTime;
}
