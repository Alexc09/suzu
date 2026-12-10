import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';

/// The words for speed and pitch (spec §4.15, §6.17), shared by the badges and the sheet.
class SpeedPitchFormat {
  SpeedPitchFormat(this._l10n)
    : _number = NumberFormat(_speedPattern, _l10n.localeName),
      _semitones = NumberFormat(_recordPitchPattern, _l10n.localeName);

  final AppLocalizations _l10n;
  final NumberFormat _number;
  final NumberFormat _semitones;

  /// Up to two decimals, no trailing zeros: 1×, 0.75×, 1.5× (the design's rounding).
  static const String _speedPattern = '0.##';

  /// One decimal for a pitch that is not whole (a record pitch, −2.81 → "−2.8"; −4.98 → "−5.0").
  /// A stand-in until the design says how it looks.
  static const String _recordPitchPattern = '0.0';

  /// U+2212, the minus sign the design uses ("−3 st"), not a hyphen.
  static const String _minusSign = '−';

  /// "1.25×".
  String speed(double speed) =>
      _l10n.speedPitchSpeedValue(_number.format(speed));

  /// "+2 st", "−3 st", "0 st"; "−2.8 st" for a pitch that is not whole.
  String pitch(num semitones) =>
      _l10n.speedPitchPitchValue(signedSemitones(semitones));

  /// "+2", "−3", "0": the pitch without its unit, for the slider's tick labels.
  String signedSemitones(num semitones) {
    final size = semitones == semitones.roundToDouble()
        ? '${semitones.abs().round()}'
        : _semitones.format(semitones.abs());
    return switch (semitones) {
      > 0 => '+$size',
      < 0 => '$_minusSign$size',
      _ => '0',
    };
  }

  /// The badge text: "1.25×", "+2 st" or "1.25× · +2 st"; null when both are normal.
  String? badge({
    required double speed,
    required double pitchSemitones,
    required bool isSpeedNormal,
    required bool isPitchNormal,
  }) {
    final parts = [
      if (!isSpeedNormal) this.speed(speed),
      if (!isPitchNormal) pitch(pitchSemitones),
    ];
    return parts.isEmpty ? null : parts.join(_separator);
  }

  static const String _separator = ' · ';
}
