import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../data/sound/autoeq_index.dart';
import '../../platform/models.dart';

/// The Sound page's words for levels, frequencies and outputs (design tonal-sound.js `sgn`,
/// `fHz`, `qTxt`).
class SoundFormat {
  SoundFormat(this.l10n)
    : _oneDecimal = NumberFormat('0.0', l10n.localeName),
      _whole = NumberFormat('0', l10n.localeName);

  final AppLocalizations l10n;
  final NumberFormat _oneDecimal;
  final NumberFormat _whole;

  /// U+2212, the minus sign the design uses, not a hyphen.
  static const String _minusSign = '−';

  /// Below this a value counts as 0 (no sign).
  static const double _zeroBelow = 0.0001;

  static const double _hzPerKilohertz = 1000;

  /// From here kilohertz lose their decimal ("12 kHz", not "12.0 kHz").
  static const double _wholeKilohertzFrom = 10000;

  /// From here Q shows without a decimal.
  static const double _wholeQFrom = 10;

  /// "+2.5", "−4.0", "0.0" (one decimal); [isWhole] gives "+6", "−15", "0".
  String signed(double value, {bool isWhole = false}) {
    final digits = (isWhole ? _whole : _oneDecimal).format(value.abs());
    if (value > _zeroBelow) return '+$digits';
    if (value < -_zeroBelow) return '$_minusSign$digits';
    return digits;
  }

  /// "+2.5 dB".
  String db(double value) => l10n.soundDbValue(signed(value));

  /// "125 Hz", "1.8 kHz", "12 kHz".
  String frequency(double hz) {
    if (hz < _hzPerKilohertz) return l10n.soundHertz(_whole.format(hz.round()));
    final kilohertz = hz / _hzPerKilohertz;
    return l10n.soundKilohertz(
      hz < _wholeKilohertzFrom ? _oneDecimal.format(kilohertz) : _whole.format(kilohertz.round()),
    );
  }

  /// "1.0", "12".
  String q(double q) => (q < _wholeQFrom ? _oneDecimal : _whole).format(q);

  /// "1.8 kHz · +2.5 dB · Q 1.0".
  String point(EqPoint point) =>
      l10n.soundPointSummary(frequency(point.frequencyHz), db(point.gainDb), q(point.q));

  /// The output's name: translated for the fixed outputs, the device's own name otherwise.
  String outputName(SoundOutput output) => switch (output.kind) {
    SoundOutputKind.phoneSpeaker => l10n.soundOutputPhone,
    SoundOutputKind.wired => l10n.soundOutputWired,
    SoundOutputKind.usb => l10n.soundOutputUsb,
    SoundOutputKind.bluetooth || SoundOutputKind.other => output.name,
  };

  static IconData outputIcon(SoundOutputKind kind) => switch (kind) {
    SoundOutputKind.phoneSpeaker => AppIcons.smartphone,
    SoundOutputKind.wired => AppIcons.headphones,
    SoundOutputKind.usb => AppIcons.usb,
    SoundOutputKind.bluetooth => AppIcons.bluetooth,
    SoundOutputKind.other => AppIcons.speaker,
  };

  /// A preset's name; an unknown id reads Custom.
  String presetName(String presetId) => switch (presetId) {
    'flat' => l10n.soundPresetFlat,
    'bass' => l10n.soundPresetBass,
    'vocal' => l10n.soundPresetVocal,
    'treble' => l10n.soundPresetTreble,
    'classical' => l10n.soundPresetClassical,
    'night' => l10n.soundPresetNight,
    _ => l10n.soundPresetCustom,
  };

  /// Quiet, Normal, Loud by their place in tuning's targets.
  String targetName(int index) => switch (index) {
    0 => l10n.soundTargetQuiet,
    1 => l10n.soundTargetNormal,
    _ => l10n.soundTargetLoud,
  };

  String fitName(AutoEqFit fit) => switch (fit) {
    AutoEqFit.overEar => l10n.autoEqFitOverEar,
    AutoEqFit.inEar => l10n.autoEqFitInEar,
    AutoEqFit.earbud => l10n.autoEqFitEarbud,
  };

  /// Under "Equalizer" in the sheet "EQ & FX": "Vocal + AutoEq · Phone speaker", "Off · …".
  String summary(SoundOutput output) {
    final sound = output.sound;
    final preset = presetName(sound.preset);
    return l10n.effectsEqualizerSummary(
      !sound.isEqOn
          ? l10n.effectsOff
          : sound.hasAutoEq
          ? l10n.effectsPresetWithAutoEq(preset)
          : preset,
      outputName(output),
    );
  }

  /// The equalizer card's subtitle: "On · Vocal", "On · Custom + AutoEq", "Off · …".
  String eqSubtitle(OutputSound sound) {
    if (!sound.isEqOn) return l10n.soundEqOff;
    final preset = presetName(sound.preset);
    return sound.hasAutoEq ? l10n.soundEqOnWithAutoEq(preset) : l10n.soundEqOn(preset);
  }
}

/// [message] with [value] in bold: the ARB sentence is built with a marker, then split there.
List<InlineSpan> spansWithBold(
  String Function(String value) message,
  String value, {
  required TextStyle boldStyle,
}) {
  const marker = '\u0000';
  final parts = message(marker).split(marker);
  return [
    for (final (index, part) in parts.indexed) ...[
      if (index > 0) TextSpan(text: value, style: boldStyle),
      TextSpan(text: part),
    ],
  ];
}
