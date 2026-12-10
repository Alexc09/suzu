import 'package:intl/intl.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../data/config/tuning.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../platform/models.dart';
import '../sound_format.dart';

/// How a setting is shown in its effect's settings.
enum EffectSettingKind { slider, choice, toggle }

/// The words for each effect's own settings (design §1j part 8): the names audio people use, the
/// line under some, the two ends of each slider and each value.
class EffectSettingWording {
  EffectSettingWording(this._l10n)
    : _format = SoundFormat(_l10n),
      _upToTwoDecimals = NumberFormat('0.##', _l10n.localeName),
      _upToOneDecimal = NumberFormat('0.#', _l10n.localeName),
      _whole = NumberFormat('0', _l10n.localeName);

  final AppLocalizations _l10n;
  final SoundFormat _format;
  final NumberFormat _upToTwoDecimals;
  final NumberFormat _upToOneDecimal;
  final NumberFormat _whole;

  static const double _hzPerKilohertz = 1000;
  static const double _msPerSecond = 1000;

  static EffectSettingKind kindOf(EffectSetting setting) => switch (setting) {
    EffectSetting.delayTime ||
    EffectSetting.vocalsBand ||
    EffectSetting.filterType ||
    EffectSetting.phaserStages => EffectSettingKind.choice,
    EffectSetting.delayPingPong || EffectSetting.eightDSync => EffectSettingKind.toggle,
    _ => EffectSettingKind.slider,
  };

  /// "Small room, Stage and Hall each start from their own settings."; null for most.
  String? noteOf(SoundEffect effect) => switch (effect) {
    SoundEffect.reverb => _l10n.effectsReverbSettingsNote,
    SoundEffect.lofi => _l10n.effectsLofiSettingsNote,
    SoundEffect.compressor => _l10n.effectsCompressorSettingsNote,
    SoundEffect.eightD => _l10n.effectsEightDSettingsNote,
    SoundEffect.filter => _l10n.effectsFilterSettingsNote,
    _ => null,
  };

  String nameOf(EffectSetting setting) => switch (setting) {
    EffectSetting.reverbDecay => _l10n.effectsDecay,
    EffectSetting.reverbPreDelay => _l10n.effectsPreDelay,
    EffectSetting.reverbHighCut => _l10n.effectsHighCut,
    EffectSetting.reverbSize => _l10n.effectsSize,
    EffectSetting.delayTime => _l10n.effectsTime,
    EffectSetting.delayFeedback ||
    EffectSetting.flangerFeedback ||
    EffectSetting.phaserFeedback => _l10n.effectsFeedback,
    EffectSetting.delayPingPong => _l10n.effectsPingPong,
    EffectSetting.delayTone => _l10n.effectsTone,
    EffectSetting.chorusRate ||
    EffectSetting.flangerRate ||
    EffectSetting.eightDRate ||
    EffectSetting.phaserRate => _l10n.effectsRate,
    EffectSetting.chorusDepth ||
    EffectSetting.flangerDepth ||
    EffectSetting.phaserDepth => _l10n.effectsDepth,
    EffectSetting.lofiCutoff => _l10n.effectsLowPass,
    EffectSetting.lofiWowFlutter => _l10n.effectsWowFlutter,
    EffectSetting.lofiDrive => _l10n.effectsDrive,
    EffectSetting.lofiCrackle => _l10n.effectsCrackle,
    EffectSetting.lofiHiss => _l10n.effectsHiss,
    EffectSetting.vocalsBand => _l10n.effectsBand,
    EffectSetting.vocalsCut => _l10n.effectsCut,
    EffectSetting.widthMonoBass => _l10n.effectsMonoBass,
    EffectSetting.compressorThreshold => _l10n.effectsThreshold,
    EffectSetting.compressorRatio => _l10n.effectsRatio,
    EffectSetting.compressorAttack => _l10n.effectsAttack,
    EffectSetting.compressorRelease => _l10n.effectsRelease,
    EffectSetting.eightDSync => _l10n.effectsEightDSync,
    EffectSetting.filterType => _l10n.effectsFilterType,
    EffectSetting.filterResonance => _l10n.effectsResonance,
    EffectSetting.phaserStages => _l10n.effectsStages,
    EffectSetting.compressorDetector ||
    EffectSetting.eightDBeats ||
    EffectSetting.eightDDepth ||
    EffectSetting.filterCutoff ||
    EffectSetting.phaserSpread => _notShown(setting),
  };

  /// [EffectSetting.isHidden]: the screens never show it.
  static Never _notShown(EffectSetting setting) =>
      throw ArgumentError.value(setting, 'setting', 'has no knob on the screen');

  /// The smaller line under the name.
  String hintOf(EffectSetting setting) => switch (setting) {
    EffectSetting.reverbDecay => _l10n.effectsDecayHint,
    EffectSetting.reverbPreDelay => _l10n.effectsPreDelayHint,
    EffectSetting.delayTime => _l10n.effectsTimeHint,
    EffectSetting.delayPingPong => _l10n.effectsPingPongHint,
    EffectSetting.lofiCrackle => _l10n.effectsCrackleHint,
    EffectSetting.vocalsBand => _l10n.effectsBandHint,
    EffectSetting.widthMonoBass => _l10n.effectsMonoBassHint,
    EffectSetting.lofiCutoff => _l10n.effectsLowPassHint,
    EffectSetting.lofiWowFlutter => _l10n.effectsWowFlutterHint,
    EffectSetting.lofiDrive => _l10n.effectsDriveHint,
    EffectSetting.lofiHiss => _l10n.effectsHissHint,
    EffectSetting.reverbHighCut => _l10n.effectsHighCutHint,
    EffectSetting.reverbSize => _l10n.effectsSizeHint,
    EffectSetting.delayFeedback => _l10n.effectsFeedbackHint,
    EffectSetting.delayTone => _l10n.effectsToneHint,
    EffectSetting.chorusRate => _l10n.effectsChorusRateHint,
    EffectSetting.chorusDepth => _l10n.effectsChorusDepthHint,
    EffectSetting.flangerRate => _l10n.effectsFlangerRateHint,
    EffectSetting.flangerDepth => _l10n.effectsFlangerDepthHint,
    EffectSetting.flangerFeedback => _l10n.effectsFlangerFeedbackHint,
    EffectSetting.vocalsCut => _l10n.effectsCutHint,
    EffectSetting.compressorThreshold => _l10n.effectsThresholdHint,
    EffectSetting.compressorRatio => _l10n.effectsRatioHint,
    EffectSetting.compressorAttack => _l10n.effectsAttackHint,
    EffectSetting.compressorRelease => _l10n.effectsReleaseHint,
    EffectSetting.eightDRate => _l10n.effectsEightDRateHint,
    EffectSetting.eightDSync => _l10n.effectsEightDSyncHint,
    EffectSetting.filterType => _l10n.effectsFilterTypeHint,
    EffectSetting.filterResonance => _l10n.effectsResonanceHint,
    EffectSetting.phaserRate => _l10n.effectsPhaserRateHint,
    EffectSetting.phaserDepth => _l10n.effectsPhaserDepthHint,
    EffectSetting.phaserFeedback => _l10n.effectsPhaserFeedbackHint,
    EffectSetting.phaserStages => _l10n.effectsStagesHint,
    EffectSetting.compressorDetector ||
    EffectSetting.eightDBeats ||
    EffectSetting.eightDDepth ||
    EffectSetting.filterCutoff ||
    EffectSetting.phaserSpread => _notShown(setting),
  };

  /// The words under a slider's two ends. Where the design names none, the value at that end.
  (String, String) endsOf(EffectSetting setting, SettingTuning range) => switch (setting) {
    EffectSetting.reverbHighCut ||
    EffectSetting.delayTone => (_l10n.effectsEndDark, _l10n.effectsEndBright),
    EffectSetting.reverbSize => (_l10n.effectsEndSmall, _l10n.effectsEndBig),
    EffectSetting.delayFeedback => (_l10n.effectsEndOneEcho, _l10n.effectsEndManyEchoes),
    EffectSetting.chorusRate ||
    EffectSetting.flangerRate ||
    EffectSetting.eightDRate ||
    EffectSetting.phaserRate => (_l10n.effectsEndSlow, _l10n.effectsEndFast),
    EffectSetting.chorusDepth ||
    EffectSetting.flangerDepth ||
    EffectSetting.phaserDepth => (_l10n.effectsEndLight, _l10n.effectsEndDeep),
    EffectSetting.flangerFeedback => (_l10n.effectsEndSoft, _l10n.effectsEndMetallic),
    EffectSetting.phaserFeedback => (_l10n.effectsEndSoft, _l10n.effectsEndSharp),
    EffectSetting.compressorRatio => (_l10n.effectsEndGentle, _l10n.effectsEndHard),
    EffectSetting.compressorAttack ||
    EffectSetting.compressorRelease => (_l10n.effectsEndFast, _l10n.effectsEndSlow),
    EffectSetting.filterResonance => (_l10n.effectsEndSmooth, _l10n.effectsEndRinging),
    // The engine's value is how much it muffles: 0 is clear.
    EffectSetting.lofiCutoff => (_l10n.effectsEndClear, _l10n.effectsEndDull),
    EffectSetting.lofiWowFlutter => (_l10n.effectsEndSteady, _l10n.effectsEndWobbly),
    EffectSetting.lofiDrive => (_l10n.effectsEndClean, _l10n.effectsEndWarm),
    EffectSetting.lofiCrackle ||
    EffectSetting.lofiHiss => (_l10n.effectsNone, _l10n.effectsEndALot),
    EffectSetting.widthMonoBass => (_l10n.effectsOff, _hertz(range.max)),
    _ => (valueOf(setting, range.min), valueOf(setting, range.max)),
  };

  /// The choices of a [EffectSettingKind.choice] setting, in order, with their words.
  List<(double, String)> choicesOf(EffectSetting setting) => switch (setting) {
    EffectSetting.delayTime => [
      (0.25, _l10n.effectsBeatQuarter),
      (0.5, _l10n.effectsBeatHalf),
      (0.75, _l10n.effectsBeatThreeQuarters),
      (1, _l10n.effectsBeatOne),
    ],
    EffectSetting.vocalsBand => [
      (0, _l10n.effectsBandNarrow),
      (1, _l10n.effectsBandNormal),
      (2, _l10n.effectsBandWide),
    ],
    EffectSetting.filterType => [
      (0, _l10n.effectsLowPass),
      (1, _l10n.effectsHighPass),
      (2, _l10n.effectsBandPass),
    ],
    EffectSetting.phaserStages => [
      for (final stages in const [4, 6, 8]) (stages.toDouble(), _whole.format(stages)),
    ],
    _ => const [],
  };

  /// "1.2 s", "None", "7 kHz", "−18 dB", "Below 150 Hz", "35%".
  String valueOf(EffectSetting setting, double value) => switch (setting) {
    EffectSetting.reverbDecay => _l10n.effectsSeconds(_upToOneDecimal.format(value)),
    EffectSetting.reverbPreDelay =>
      value == 0 ? _l10n.effectsNone : _l10n.effectsMilliseconds(_whole.format(value)),
    EffectSetting.reverbHighCut => _hertz(value),
    EffectSetting.chorusRate ||
    EffectSetting.flangerRate ||
    EffectSetting.phaserRate => _l10n.soundHertz(_upToTwoDecimals.format(value)),
    EffectSetting.eightDRate => _l10n.soundHertz(_upToTwoDecimals.format(value)),
    EffectSetting.compressorThreshold => _l10n.soundDbValue(_format.signed(value, isWhole: true)),
    EffectSetting.compressorRatio => _l10n.effectsRatioValue(_upToOneDecimal.format(value)),
    EffectSetting.compressorAttack => _l10n.effectsMilliseconds(_whole.format(value)),
    // 1000 ms reads "1 s".
    EffectSetting.compressorRelease =>
      value >= _msPerSecond
          ? _l10n.effectsSeconds(_upToOneDecimal.format(value / _msPerSecond))
          : _l10n.effectsMilliseconds(_whole.format(value)),
    EffectSetting.lofiCrackle ||
    EffectSetting.lofiHiss => value == 0 ? _l10n.effectsNone : _percent(value),
    EffectSetting.vocalsCut => _l10n.soundDbValue(_format.signed(-value, isWhole: true)),
    EffectSetting.widthMonoBass =>
      value == 0 ? _l10n.effectsOff : _l10n.effectsBelow(_hertz(value)),
    EffectSetting.delayTime ||
    EffectSetting.vocalsBand ||
    EffectSetting.filterType ||
    EffectSetting.phaserStages => choicesOf(setting).firstWhere((choice) => choice.$1 == value).$2,
    _ => _percent(value),
  };

  String _percent(double value) => _l10n.effectsPercent(value.round());

  /// "150 Hz", "7 kHz", "3.8 kHz".
  String _hertz(double hz) => hz < _hzPerKilohertz
      ? _l10n.soundHertz(_whole.format(hz))
      : _l10n.soundKilohertz(_upToOneDecimal.format(hz / _hzPerKilohertz));
}
