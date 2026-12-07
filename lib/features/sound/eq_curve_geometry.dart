import 'dart:math' as math;
import 'dart:ui';

import '../../data/sound/eq_math.dart';

/// Where frequencies and levels sit on the equalizer graph (design tonal-sound.js `gx`, `gy`,
/// `fx`, `dby`): a log axis from 20 Hz to 20 kHz and ±15 dB, with room for the dB words at the left
/// and the frequencies below.
class EqCurveGeometry {
  const EqCurveGeometry(this.size);

  final Size size;

  /// The graph shows −this to +this dB.
  static const double rangeDb = 15;

  /// Curve values past the range are drawn this far beyond it, then clipped.
  static const double overdrawDb = 2;

  /// Space above the plot, and below it for the frequency labels.
  static const double topGap = 10;
  static const double bottomGap = 26;

  /// Space at the left for the dB words, and at the right.
  static const double leftGap = 34;
  static const double rightGap = 10;

  /// Height in Simple and Advanced (spec §2 "EQ curve").
  static const double simpleHeight = 196;
  static const double advancedHeight = 252;

  double get plotHeight => size.height - topGap - bottomGap;
  double get plotWidth => size.width - leftGap - rightGap;

  static final double _decades = math.log(EqMath.highestHz / EqMath.lowestHz);

  double xOf(double hz) => leftGap + plotWidth * math.log(hz / EqMath.lowestHz) / _decades;

  double yOf(double db) =>
      topGap +
      (rangeDb - db.clamp(-rangeDb - overdrawDb, rangeDb + overdrawDb)) /
          (2 * rangeDb) *
          plotHeight;

  double frequencyAt(double x) =>
      EqMath.lowestHz *
      math.pow(EqMath.highestHz / EqMath.lowestHz, ((x - leftGap) / plotWidth).clamp(0.0, 1.0));

  double dbAt(double y) => rangeDb - (y - topGap) / plotHeight * 2 * rangeDb;

  Offset pointAt(double hz, double db) => Offset(xOf(hz), yOf(db));

  Rect get plotRect => Rect.fromLTWH(leftGap, topGap, plotWidth, plotHeight);
}
