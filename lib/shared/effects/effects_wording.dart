import '../../core/l10n/app_localizations.dart';
import '../../data/sound/effects_controller.dart';

/// The words for the effects, in the sheet "EQ & FX" and on the player's badge.
class EffectsWording {
  const EffectsWording(this._l10n);

  final AppLocalizations _l10n;

  /// Longer or more names than this read "4 effects on".
  static const int _longestLine = 34;
  static const int _mostNames = 3;

  static const String _separator = ', ';

  String nameOf(SoundEffect effect) => switch (effect) {
    SoundEffect.reverb => _l10n.effectsReverb,
    SoundEffect.delay => _l10n.effectsDelay,
    SoundEffect.chorus => _l10n.effectsChorus,
    SoundEffect.flanger => _l10n.effectsFlanger,
    SoundEffect.lofi => _l10n.effectsLofi,
    SoundEffect.compressor => _l10n.effectsCompressor,
    SoundEffect.eightD => _l10n.effectsEightD,
    SoundEffect.filter => _l10n.effectsFilter,
    SoundEffect.phaser => _l10n.effectsPhaser,
    SoundEffect.lowerVocals => _l10n.effectsLowerVocals,
    SoundEffect.stereoWidth => _l10n.effectsStereoWidth,
  };

  /// [id] is one of `EffectsTuning.readyMadeIds`.
  String readyMadeName(String id) => switch (id) {
    'slowed' => _l10n.effectsSlowedReverb,
    'nightcore' => _l10n.effectsNightcore,
    'vaporwave' => _l10n.effectsVaporwave,
    'lofi' => _l10n.effectsLofi,
    'oldRadio' => _l10n.effectsOldRadio,
    'dreamy' => _l10n.effectsDreamy,
    'cathedral' => _l10n.effectsCathedral,
    'singAlong' => _l10n.effectsSingAlong,
    _ => throw ArgumentError.value(id, 'id', 'a ready-made sound without a name'),
  };

  /// "35%", "40% wider", "Off", "Original".
  String amount(SoundEffect effect, int amount) {
    if (effect != SoundEffect.stereoWidth) {
      return amount == 0 ? _l10n.effectsOff : _l10n.effectsPercent(amount);
    }
    return switch (amount) {
      0 => _l10n.effectsOriginalWidth,
      > 0 => _l10n.effectsWider(amount),
      _ => _l10n.effectsNarrower(-amount),
    };
  }

  /// "Reverb, Lo-fi", or the picked ready-made sound.
  String names(EffectsSummary summary) => _names(summary).join(_separator);

  /// Under "Effects": what is on, as far as it fits.
  String line(EffectsSummary summary) {
    if (summary.isOff) return _l10n.effectsAllOff;
    final names = _names(summary);
    final all = names.join(_separator);
    final isLong = names.length > _mostNames || all.length > _longestLine;
    return isLong ? _l10n.effectsCountOn(names.length) : all;
  }

  List<String> _names(EffectsSummary summary) {
    if (summary.pickedId case final id?) return [readyMadeName(id)];
    return [
      // What is left of "Slowed + reverb", "Vaporwave" or "Nightcore" once it is un-picked.
      if (summary.hasSpeed)
        summary.isSpedUp ? _l10n.effectsSpedUp : _l10n.effectsSlowed
      else if (summary.hasPitch)
        // A pitch lent before Pitch follows speed (saved by an older version).
        summary.isPitchHigher ? _l10n.effectsHigherPitch : _l10n.effectsLowerPitch
      else if (summary.hasPitchFollowsSpeed)
        _l10n.effectsPitchFollowsSpeed,
      for (final effect in summary.effects) nameOf(effect),
    ];
  }
}
