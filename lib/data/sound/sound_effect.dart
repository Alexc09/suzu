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
