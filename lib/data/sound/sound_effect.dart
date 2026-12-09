import '../../platform/models.dart';

/// The single effects, in the order of the tiles. The two that a mono song speaks about come last,
/// so their message below the tiles moves no tile.
enum SoundEffect {
  reverb,
  delay,
  chorus,
  flanger,
  lofi,
  lowerVocals,
  stereoWidth;

  /// 0 is off; for [stereoWidth] it is the original.
  int amountIn(SoundEffects effects) => switch (this) {
    reverb => effects.reverb,
    delay => effects.delay,
    chorus => effects.chorus,
    flanger => effects.flanger,
    lofi => effects.lofi,
    lowerVocals => effects.lowerVocals,
    stereoWidth => effects.stereoWidth,
  };

  SoundEffects withAmount(SoundEffects effects, int amount) => switch (this) {
    reverb => effects.copyWith(reverb: amount),
    delay => effects.copyWith(delay: amount),
    chorus => effects.copyWith(chorus: amount),
    flanger => effects.copyWith(flanger: amount),
    lofi => effects.copyWith(lofi: amount),
    lowerVocals => effects.copyWith(lowerVocals: amount),
    stereoWidth => effects.copyWith(stereoWidth: amount),
  };
}

extension EffectSettingOf on EffectSetting {
  /// The tile it belongs to.
  SoundEffect get effect => switch (this) {
    EffectSetting.reverbDecay ||
    EffectSetting.reverbPreDelay ||
    EffectSetting.reverbHighCut ||
    EffectSetting.reverbSize => SoundEffect.reverb,
    EffectSetting.delayTime ||
    EffectSetting.delayFeedback ||
    EffectSetting.delayPingPong ||
    EffectSetting.delayTone => SoundEffect.delay,
    EffectSetting.chorusRate || EffectSetting.chorusDepth => SoundEffect.chorus,
    EffectSetting.flangerRate ||
    EffectSetting.flangerDepth ||
    EffectSetting.flangerFeedback => SoundEffect.flanger,
    EffectSetting.lofiCutoff ||
    EffectSetting.lofiWowFlutter ||
    EffectSetting.lofiDrive ||
    EffectSetting.lofiCrackle ||
    EffectSetting.lofiHiss => SoundEffect.lofi,
    EffectSetting.vocalsBand || EffectSetting.vocalsCut => SoundEffect.lowerVocals,
    EffectSetting.widthMonoBass => SoundEffect.stereoWidth,
  };

  /// The reverb is built anew for it: a slider sends it when the finger lets go, not during the drag.
  bool get isAppliedOnRelease =>
      this == EffectSetting.reverbDecay ||
      this == EffectSetting.reverbPreDelay ||
      this == EffectSetting.reverbSize;
}

extension SoundEffectSettings on SoundEffect {
  /// Its settings, in the order of the knobs.
  List<EffectSetting> get settings => [
    for (final setting in EffectSetting.values)
      if (setting.effect == this) setting,
  ];
}
