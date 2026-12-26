import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/format/duration_format.dart';
import 'trim_selection.dart';

/// The part of the song the waveform shows (design tonal-trim.js, "the part in view"): from the
/// whole song down to [closestMs]. It never leaves the song.
@immutable
class TrimViewport {
  const TrimViewport._({
    required this.durationMs,
    required this.closestMs,
    required this.fromMs,
    required this.spanMs,
  });

  TrimViewport.whole({required this.durationMs, required this.closestMs})
    : fromMs = 0,
      spanMs = math.max(1, durationMs).toDouble();

  final int durationMs;
  final int closestMs;
  final double fromMs;
  final double spanMs;

  /// Differences below this (half a step of a handle) don't count.
  static const double _toleranceMs = 50;

  /// A page turns when the playhead passes this share of it, and the next one starts with the
  /// playhead at [_turnedPlayhead].
  static const double _turnAt = 0.94;
  static const double _turnedPlayhead = 0.1;

  /// The strip's keyboard and screen-reader step, as a share of the part in view.
  static const double scrollStep = 0.2;

  /// Below this the times under the waveform show tenths.
  static const double _tenthsBelowMs = 60 * 1000;

  double get toMs => fromMs + spanMs;
  double get _wholeMs => math.max(1, durationMs).toDouble();
  double get _smallestSpanMs => math.min(closestMs.toDouble(), _wholeMs);

  bool get isZoomed => spanMs < _wholeMs - _toleranceMs;
  bool get canZoomIn => spanMs > _smallestSpanMs + _toleranceMs;
  bool get isAtEnd => toMs >= _wholeMs - _toleranceMs;

  bool contains(num ms) => ms >= fromMs - _toleranceMs && ms <= toMs + _toleranceMs;

  /// 0 at the waveform's left side, 1 at its right; outside that for a moment out of view.
  double fractionOf(num ms) => (ms - fromMs) / spanMs;

  double msAt(double fraction) => fromMs + fraction * spanMs;

  TrimViewport show({required double fromMs, double? spanMs}) {
    final span = (spanMs ?? this.spanMs).clamp(_smallestSpanMs, _wholeMs);
    return TrimViewport._(
      durationMs: durationMs,
      closestMs: closestMs,
      fromMs: fromMs.clamp(0, _wholeMs - span),
      spanMs: span,
    );
  }

  /// [spanMs] long, with the moment [ms] at [fraction] across the waveform (a pinch keeps the
  /// moment between the fingers under them).
  TrimViewport holding(double ms, {required double fraction, required double spanMs}) {
    final span = spanMs.clamp(_smallestSpanMs, _wholeMs);
    return show(fromMs: ms - fraction * span, spanMs: span);
  }

  TrimViewport scrolledBy(double share) => show(fromMs: fromMs + share * spanMs);

  /// Scrolled so [ms] is in the middle, unless it shows already.
  TrimViewport revealing(num ms) => contains(ms) ? this : show(fromMs: ms - spanMs / 2);

  /// For a preview that starts at [ms]: the same, with the moment near the left side.
  TrimViewport startingAt(double ms) => contains(ms) ? this : _turnedTo(ms);

  /// The next page once the playhead at [ms] is near the right side.
  TrimViewport following(double ms) =>
      isZoomed && !isAtEnd && fractionOf(ms) > _turnAt ? _turnedTo(ms) : this;

  TrimViewport _turnedTo(double ms) => show(fromMs: ms - spanMs * _turnedPlayhead);

  /// A time under the waveform.
  String formatTime(double ms, String localeName) => spanMs < _tenthsBelowMs
      ? formatTrimTime(ms.round(), localeName)
      : formatSongDuration(Duration(milliseconds: ms.round()));

  @override
  bool operator ==(Object other) =>
      other is TrimViewport &&
      other.durationMs == durationMs &&
      other.closestMs == closestMs &&
      other.fromMs == fromMs &&
      other.spanMs == spanMs;

  @override
  int get hashCode => Object.hash(durationMs, closestMs, fromMs, spanMs);
}

/// One press of a zoom button: twice as close (or as far), round [aroundMs].
class TrimZoomMove {
  TrimZoomMove(this.from, {required double aroundMs, required bool isZoomingIn})
    : _aroundMs = from.contains(aroundMs) ? aroundMs : from.msAt(0.5),
      _spanTo = from.show(fromMs: 0, spanMs: from.spanMs * (isZoomingIn ? 0.5 : 2)).spanMs {
    _fractionFrom = from.fractionOf(_aroundMs).clamp(0, 1);
    // A moment at the very edge moves a little inwards, so both sides of it can be seen.
    _fractionTo = isZoomingIn ? _fractionFrom.clamp(_edgeRoom, 1 - _edgeRoom) : _fractionFrom;
  }

  static const Duration length = Duration(milliseconds: 240);
  static const double _edgeRoom = 0.2;

  final TrimViewport from;
  final double _aroundMs;
  final double _spanTo;
  late final double _fractionFrom;
  late final double _fractionTo;

  /// The view at [progress] (0–1) of the move. The span changes by the same factor in each
  /// moment, so the zoom looks even.
  TrimViewport at(double progress) => from.holding(
    _aroundMs,
    fraction: _fractionFrom + (_fractionTo - _fractionFrom) * progress,
    spanMs: from.spanMs * math.pow(_spanTo / from.spanMs, progress),
  );
}
