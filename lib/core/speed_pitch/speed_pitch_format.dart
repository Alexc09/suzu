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

  /// Rounded to 0.1 for what is shown, with no ".0" on whole numbers (design, Pitch follows speed):
  /// −2.81 → "−2.8", −4.98 → "−5".
  static const String _recordPitchPattern = '0.#';

  /// U+2212, the minus sign the design uses ("−3 st"), not a hyphen.
  static const String _minusSign = '−';

  /// "1.25×".
  String speed(double speed) => _l10n.speedPitchSpeedValue(_number.format(speed));

  /// "+2 st", "−3 st", "0 st"; "−2.8 st" for a pitch that is not whole.
  String pitch(num semitones) => _l10n.speedPitchPitchValue(signedSemitones(semitones));

  /// "+2", "−3", "0", "−2.8": the pitch without its unit, for the slider's tick labels and the
  /// chords' speed chip. A pitch that rounds to 0 shows "0".
  String signedSemitones(num semitones) {
    final size = _semitones.format(semitones.abs());
    if (size == '0') return '0';
    return semitones > 0 ? '+$size' : '$_minusSign$size';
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

  /// The chords' speed chip: as [badge], with the pitch's number only ("0.85× · −2.8").
  String? chip({
    required double speed,
    required double pitchSemitones,
    required bool isSpeedNormal,
    required bool isPitchNormal,
  }) {
    final parts = [
      if (!isSpeedNormal) this.speed(speed),
      if (!isPitchNormal) signedSemitones(pitchSemitones),
    ];
    return parts.isEmpty ? null : parts.join(_separator);
  }

  static const String _separator = ' · ';
}
