import '../../platform/models.dart';

/// The single effects. The sheet shows [shownInSheet], in the order of the tiles; the two that a
/// mono song speaks about come last, so their message below the tiles moves no tile.
enum SoundEffect {
  reverb,
  delay,
  chorus,
  flanger,
  lofi,
  compressor,
  eightD,
  filter,
  phaser,
  lowerVocals,
  stereoWidth;

  /// The tiles of the sheet, in their order (design §1j part 9): by family, the sweeps together,
  /// then movement and tone, and the two a mono song speaks about last.
  static const List<SoundEffect> shownInSheet = [
    reverb,
    delay,
    chorus,
    flanger,
    phaser,
    eightD,
    filter,
    lofi,
    compressor,
    lowerVocals,
    stereoWidth,
  ];

  /// 0 is off; for [stereoWidth] it is the original.
  int amountIn(SoundEffects effects) => switch (this) {
    reverb => effects.reverb,
    delay => effects.delay,
    chorus => effects.chorus,
    flanger => effects.flanger,
    lofi => effects.lofi,
    compressor => effects.compressor,
    eightD => effects.eightD,
    filter => effects.filter,
    phaser => effects.phaser,
    lowerVocals => effects.lowerVocals,
    stereoWidth => effects.stereoWidth,
  };

  SoundEffects withAmount(SoundEffects effects, int amount) => switch (this) {
    reverb => effects.copyWith(reverb: amount),
    delay => effects.copyWith(delay: amount),
    chorus => effects.copyWith(chorus: amount),
    flanger => effects.copyWith(flanger: amount),
    lofi => effects.copyWith(lofi: amount),
    compressor => effects.copyWith(compressor: amount),
    eightD => effects.copyWith(eightD: amount),
    filter => effects.copyWith(filter: amount),
    phaser => effects.copyWith(phaser: amount),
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
    EffectSetting.compressorThreshold ||
    EffectSetting.compressorRatio ||
    EffectSetting.compressorAttack ||
    EffectSetting.compressorRelease ||
    EffectSetting.compressorDetector => SoundEffect.compressor,
    EffectSetting.eightDRate ||
    EffectSetting.eightDSync ||
    EffectSetting.eightDBeats ||
    EffectSetting.eightDDepth => SoundEffect.eightD,
    EffectSetting.filterType ||
    EffectSetting.filterCutoff ||
    EffectSetting.filterResonance => SoundEffect.filter,
    EffectSetting.phaserRate ||
    EffectSetting.phaserDepth ||
    EffectSetting.phaserFeedback ||
    EffectSetting.phaserStages ||
    EffectSetting.phaserSpread => SoundEffect.phaser,
  };

  /// The screens show no knob for it, so it stays at the engine's standard: 8D's depth and the
  /// filter's cutoff are their tiles' amounts (design §1j part 9).
  bool get isHidden => switch (this) {
    EffectSetting.compressorDetector ||
    EffectSetting.eightDBeats ||
    EffectSetting.eightDDepth ||
    EffectSetting.filterCutoff ||
    EffectSetting.phaserSpread => true,
    _ => false,
  };

  /// The reverb is built anew for it: a slider sends it when the finger lets go, not during the drag.
  bool get isAppliedOnRelease =>
      this == EffectSetting.reverbDecay ||
      this == EffectSetting.reverbPreDelay ||
      this == EffectSetting.reverbSize;
}

extension SoundEffectSettings on SoundEffect {
  /// Its knobs, in their order.
  List<EffectSetting> get settings => [
    for (final setting in EffectSetting.values)
      if (setting.effect == this && !setting.isHidden) setting,
  ];
}
