import 'dart:math' as math;

import 'package:flutter/physics.dart';

import 'recent_row_geometry.dart';

/// How the "Recently played" row answers a finger (design "Glide", tonal-recent.js). Travel is in
/// dp, speed in dp per ms; a higher travel shows later cards.
abstract final class RecentRowMotion {
  static final SpringDescription spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 280,
    ratio: 0.95,
  );

  /// The spring is done when it is this close, in dp, and slower than this, in dp per second.
  static const Tolerance springTolerance = Tolerance(distance: 0.1, velocity: 2);

  /// Faster than this is a flick: it goes to the next card.
  static const double flickSpeed = 0.25;

  /// Slower than a flick: this share of the way is enough to change card.
  static const double pullShare = 0.35;

  /// A flick that only just passed a card stops at that card.
  static const double _justPassedCards = 1.12;

  /// The row is moving, not resting, when it is further than this from its goal.
  static const double movingDistance = 4;

  /// How far the ends give.
  static const double _bandGive = 0.55;

  static const double _speedWindowMs = 80;
  static const double _stoppedAfterMs = 60;
  static const double _shortestSpanMs = 4;
  static const double _topSpeed = 6;

  /// Past an end by [distance] shows as this much: the ends give like rubber.
  static double band(double distance, double viewWidth) =>
      viewWidth * (1 - 1 / (distance * _bandGive / viewWidth + 1));

  static double _unband(double shown, double viewWidth) =>
      shown * viewWidth / (_bandGive * (viewWidth - shown));

  /// The travel shown for the finger travel [raw].
  static double give(double raw, double end, double viewWidth) {
    if (raw < 0) return -band(-raw, viewWidth);
    if (raw > end) return end + band(raw - end, viewWidth);
    return raw;
  }

  /// The finger travel that shows as [travel]: the inverse of [give].
  static double ungive(double travel, double end, double viewWidth) {
    if (travel < 0) return -_unband(-travel, viewWidth);
    if (travel > end) return end + _unband(travel - end, viewWidth);
    return travel;
  }

  /// The card to stop at after letting go at place [p] (in cards) with [speed], having started at
  /// card [from].
  static int cardAfterRelease({
    required RecentRowGeometry geometry,
    required double travel,
    required double speed,
    required int from,
  }) {
    final p = geometry.cardsAt(travel);
    if (travel <= 0 || travel >= geometry.end) return p.round();
    final gone = p - from;
    if (speed.abs() > flickSpeed) {
      final isJustPassed = gone * speed > 0 && gone.abs() > 1 && gone.abs() < _justPassedCards;
      if (isJustPassed) return p.round();
      return speed > 0 ? p.floor() + 1 : p.ceil() - 1;
    }
    return p > from ? (p + 1 - pullShare).floor() : (p - 1 + pullShare).ceil();
  }

  /// The spring's starting speed in dp per second: a very hard flick may not shoot past the card.
  static double startVelocity(double speed, double distance) {
    final top = math.sqrt(spring.stiffness) * distance.abs() * 1.3 + 200;
    return (speed * 1000).clamp(-top, top);
  }
}

/// The finger's speed over its last 80 ms.
class RecentRowSpeed {
  final List<({double timeMs, double travel})> _points = [];

  void add(Duration time, double travel) {
    final timeMs = time.inMicroseconds / Duration.microsecondsPerMillisecond;
    _points.add((timeMs: timeMs, travel: travel));
    while (_points.length > 2 && timeMs - _points.first.timeMs > RecentRowMotion._speedWindowMs) {
      _points.removeAt(0);
    }
  }

  /// Speed at [releaseTime], in dp per ms; 0 when the finger had stopped.
  double at(Duration releaseTime) {
    if (_points.length < 2) return 0;
    final first = _points.first;
    final last = _points.last;
    final releaseMs = releaseTime.inMicroseconds / Duration.microsecondsPerMillisecond;
    final span = last.timeMs - first.timeMs;
    if (releaseMs - last.timeMs > RecentRowMotion._stoppedAfterMs ||
        span < RecentRowMotion._shortestSpanMs) {
      return 0;
    }
    return ((last.travel - first.travel) / span).clamp(
      -RecentRowMotion._topSpeed,
      RecentRowMotion._topSpeed,
    );
  }
}
