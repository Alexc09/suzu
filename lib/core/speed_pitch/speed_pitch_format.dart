import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';

/// The words for speed and pitch (spec §4.15, §6.17), shared by the badges and the sheet.
class SpeedPitchFormat {
  SpeedPitchFormat(this._l10n)
    : _number = NumberFormat(_speedPattern, _l10n.localeName);

  final AppLocalizations _l10n;
  final NumberFormat _number;

  /// Up to two decimals, no trailing zeros: 1×, 0.75×, 1.5× (the design's rounding).
  static const String _speedPattern = '0.##';

  /// U+2212, the minus sign the design uses ("−3 st"), not a hyphen.
  static const String _minusSign = '−';

  /// "1.25×".
  String speed(double speed) =>
      _l10n.speedPitchSpeedValue(_number.format(speed));

  /// "+2 st", "−3 st", "0 st".
  String pitch(int semitones) =>
      _l10n.speedPitchPitchValue(signedSemitones(semitones));

  /// "+2", "−3", "0": the pitch without its unit, for the slider's tick labels.
  String signedSemitones(int semitones) => switch (semitones) {
    > 0 => '+$semitones',
    < 0 => '$_minusSign${-semitones}',
    _ => '0',
  };

  /// The badge text: "1.25×", "+2 st" or "1.25× · +2 st"; null when both are normal.
  String? badge({
    required double speed,
    required int pitchSemitones,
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
