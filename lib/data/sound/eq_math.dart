import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../platform/models.dart';

/// The equalizer maths of the design (tonal-sound.js `coefs`, `magDB`, `response`, `autoPre`,
/// `clipInfo`; spec §6.16). The Kotlin sound engine (`EqCurve`, `BiquadDesign`) uses the same
/// grid, filters and preamp rule, so the curve, the "may distort" warning and the sound agree.
/// These numbers are part of that contract, not tuning: change them on both sides or not at all.
abstract final class EqMath {
  /// The curve is measured as if at this sample rate.
  static const double sampleRateHz = 48000;

  /// Log-spaced points from [lowestHz] to [highestHz].
  static const int gridPointCount = 181;
  static const double lowestHz = 20;
  static const double highestHz = 20000;

  /// Bass: a low shelf here; Treble: a high shelf there; both with [shelfQ].
  static const double bassHz = 105;
  static const double trebleHz = 8000;
  static const double shelfQ = 0.7;

  /// Filters closer to 0 dB than this are left out (as Kotlin does).
  static const double silentFilterDb = 0.001;

  /// A peak at or below this needs no preamp, and an overshoot at or below it does not clip.
  static const double headroomToleranceDb = 0.05;

  /// The auto preamp is rounded to this step.
  static const double preampStepDb = 0.5;

  /// The [gridPointCount] frequencies the curve is drawn and measured at.
  static final List<double> grid = List.unmodifiable([
    for (var i = 0; i < gridPointCount; i++)
      lowestHz * math.pow(highestHz / lowestHz, i / (gridPointCount - 1)),
  ]);

  /// Every filter of [sound] in the order Kotlin runs them: AutoEq, then Bass, Treble and the
  /// points. Filters within [silentFilterDb] of 0 are left out.
  static List<EqFilter> filtersOf(OutputSound sound) => [
    ...sound.autoEqFilters,
    EqFilter(type: EqFilterType.lowShelf, frequencyHz: bassHz, gainDb: sound.bassDb, q: shelfQ),
    EqFilter(
      type: EqFilterType.highShelf,
      frequencyHz: trebleHz,
      gainDb: sound.trebleDb,
      q: shelfQ,
    ),
    for (final point in sound.points) peakOf(point),
  ].where((filter) => filter.gainDb.abs() > silentFilterDb).toList();

  static EqFilter peakOf(EqPoint point) => EqFilter(
    type: EqFilterType.peak,
    frequencyHz: point.frequencyHz,
    gainDb: point.gainDb,
    q: point.q,
  );

  /// The summed response of [filters] in dB at each [grid] frequency.
  static List<double> response(List<EqFilter> filters) {
    final designs = [
      for (final filter in filters)
        if (filter.gainDb.abs() > silentFilterDb) BiquadCoefficients.of(filter),
    ];
    return List.unmodifiable([
      for (final frequency in grid)
        designs.fold<double>(0, (sum, design) => sum + design.magnitudeDb(frequency)),
    ]);
  }

  /// The whole curve of [sound] (with the equalizer on).
  static List<double> curveOf(OutputSound sound) => response(filtersOf(sound));

  static double peakOfCurve(List<double> curve) => curve.fold(double.negativeInfinity, math.max);

  /// Minus the peak, rounded up to 0.5 dB; 0 when the peak is at most 0.05 dB.
  static double autoPreampDb(double peakDb) =>
      peakDb <= headroomToleranceDb ? 0 : -_roundUpWithSlack(peakDb);

  /// The preamp that applies: auto from the curve, or the one the user set.
  static double preampOf(OutputSound sound, {List<double>? curve}) =>
      sound.isPreampAuto ? autoPreampDb(peakOfCurve(curve ?? curveOf(sound))) : sound.preampDb;

  /// How far the curve goes above full scale after the preamp, or null when it does not (or the
  /// equalizer is off).
  static ClipInfo? clipInfoOf(OutputSound sound) {
    if (!sound.isEqOn) return null;
    final curve = curveOf(sound);
    final overDb = peakOfCurve(curve) + preampOf(sound, curve: curve);
    if (overDb <= headroomToleranceDb) return null;
    return ClipInfo(overDb: overDb, lowerByDb: _roundUpWithSlack(overDb));
  }

  /// The design's `Math.ceil(x * 2 - 0.1) / 2`: x rounded up to 0.5 dB, with 0.05 dB of slack.
  static double _roundUpWithSlack(double db) =>
      ((db - headroomToleranceDb) / preampStepDb).ceilToDouble() * preampStepDb;
}

/// How much the curve clips and how far "Lower preamp" lowers it.
@immutable
class ClipInfo {
  const ClipInfo({required this.overDb, required this.lowerByDb});

  /// Peak plus preamp, above 0 dB.
  final double overDb;

  /// [overDb] rounded up to 0.5 dB.
  final double lowerByDb;
}

/// One RBJ Audio EQ Cookbook biquad, normalised so it can be evaluated at any frequency.
@immutable
class BiquadCoefficients {
  const BiquadCoefficients(this.b0, this.b1, this.b2, this.a0, this.a1, this.a2);

  factory BiquadCoefficients.of(EqFilter filter) {
    final a = math.pow(10, filter.gainDb / 40).toDouble();
    final w0 = 2 * math.pi * filter.frequencyHz / EqMath.sampleRateHz;
    final cosW = math.cos(w0);
    final alpha = math.sin(w0) / (2 * filter.q);
    final shelfTerm = 2 * math.sqrt(a) * alpha;
    return switch (filter.type) {
      EqFilterType.peak => BiquadCoefficients(
        1 + alpha * a,
        -2 * cosW,
        1 - alpha * a,
        1 + alpha / a,
        -2 * cosW,
        1 - alpha / a,
      ),
      EqFilterType.lowShelf => BiquadCoefficients(
        a * ((a + 1) - (a - 1) * cosW + shelfTerm),
        2 * a * ((a - 1) - (a + 1) * cosW),
        a * ((a + 1) - (a - 1) * cosW - shelfTerm),
        (a + 1) + (a - 1) * cosW + shelfTerm,
        -2 * ((a - 1) + (a + 1) * cosW),
        (a + 1) + (a - 1) * cosW - shelfTerm,
      ),
      EqFilterType.highShelf => BiquadCoefficients(
        a * ((a + 1) + (a - 1) * cosW + shelfTerm),
        -2 * a * ((a - 1) + (a + 1) * cosW),
        a * ((a + 1) + (a - 1) * cosW - shelfTerm),
        (a + 1) - (a - 1) * cosW + shelfTerm,
        2 * ((a - 1) - (a + 1) * cosW),
        (a + 1) - (a - 1) * cosW - shelfTerm,
      ),
    };
  }

  final double b0, b1, b2, a0, a1, a2;

  /// |H(e^jw)| in dB at [frequencyHz].
  double magnitudeDb(double frequencyHz) {
    final w = 2 * math.pi * frequencyHz / EqMath.sampleRateHz;
    final cos1 = math.cos(w), sin1 = math.sin(w), cos2 = math.cos(2 * w), sin2 = math.sin(2 * w);
    final numReal = b0 + b1 * cos1 + b2 * cos2, numImag = b1 * sin1 + b2 * sin2;
    final denReal = a0 + a1 * cos1 + a2 * cos2, denImag = a1 * sin1 + a2 * sin2;
    return 10 *
        math.log(
          (numReal * numReal + numImag * numImag) / (denReal * denReal + denImag * denImag),
        ) /
        math.ln10;
  }
}
