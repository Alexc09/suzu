import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/speed_pitch/speed_pitch_format.dart';
import '../../data/playback/speed_pitch.dart';
import '../../data/sound/effects_controller.dart';
import '../../data/sound/filter_cutoff.dart';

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

  /// The name of the sound [id]: [ownName] when it is one of Your sounds.
  String soundName(String id, {String? ownName}) => ownName ?? readyMadeName(id);

  /// "Nightcore" or "Gym": the sound that is picked, or that was changed since. Null: set by hand.
  String? sourceName(EffectsSummary summary) => switch (summary.sourceId) {
    null => null,
    final id => soundName(id, ownName: summary.ownName),
  };

  /// "35%", "40% wider", "Off", "Original"; on Filter where it cuts with [filterType] (one of
  /// [FilterCutoff]'s types): "Below 2 kHz", "Above 200 Hz", "120 Hz–5.3 kHz".
  String amount(SoundEffect effect, int amount, {int filterType = FilterCutoff.lowPass}) {
    if (effect == SoundEffect.filter && amount != 0) return _cutoff(amount, filterType);
    if (effect != SoundEffect.stereoWidth) {
      return amount == 0 ? _l10n.effectsOff : _l10n.effectsPercent(amount);
    }
    return switch (amount) {
      0 => _l10n.effectsOriginalWidth,
      > 0 => _l10n.effectsWider(amount),
      _ => _l10n.effectsNarrower(-amount),
    };
  }

  String _cutoff(int amount, int filterType) => switch (filterType) {
    FilterCutoff.highPass => _l10n.effectsAbove(hertz(FilterCutoff.highPassHz(amount))),
    FilterCutoff.bandPass => _l10n.effectsFrequencyRange(
      hertz(FilterCutoff.bandHz(amount).$1),
      hertz(FilterCutoff.bandHz(amount).$2),
    ),
    _ => _l10n.effectsBelow(hertz(FilterCutoff.lowPassHz(amount))),
  };

  static const double _hzPerKilohertz = 1000;
  static const double _wholeKilohertzFrom = 10000;
  static const double _hertzStep = 10;

  /// Rounded as the design shows a cutoff: to 10 Hz below 1 kHz ("120 Hz"), to 0.1 kHz up to
  /// 10 kHz ("5.3 kHz"), to whole kHz above ("16 kHz").
  String hertz(double hz) {
    if (hz < _hzPerKilohertz) {
      final rounded = (hz / _hertzStep).round() * _hertzStep;
      if (rounded < _hzPerKilohertz) {
        return _l10n.soundHertz(NumberFormat('0', _l10n.localeName).format(rounded));
      }
    }
    final kilohertz = hz / _hzPerKilohertz;
    final format = NumberFormat(hz < _wholeKilohertzFrom ? '0.#' : '0', _l10n.localeName);
    return _l10n.soundKilohertz(format.format(kilohertz));
  }

  /// "Reverb, Lo-fi", or the picked sound, or "Nightcore, changed".
  String names(EffectsSummary summary) =>
      _soundLine(summary) ?? _partsOf(summary.speedPitch, summary.effects).join(_separator);

  /// Under "Effects": what is on, as far as it fits.
  String line(EffectsSummary summary) {
    if (summary.isOff) return _l10n.effectsAllOff;
    if (_soundLine(summary) case final sound?) return sound;
    final names = _partsOf(summary.speedPitch, summary.effects);
    final all = names.join(_separator);
    final isLong = names.length > _mostNames || all.length > _longestLine;
    return isLong ? _l10n.effectsCountOn(names.length) : all;
  }

  String? _soundLine(EffectsSummary summary) {
    final name = sourceName(summary);
    if (name == null || summary.pickedId != null) return name;
    return _l10n.effectsChangedSound(name);
  }

  /// "Speed 0.85×, 4 effects": the line of one of Your sounds in their list.
  String shortLine(SoundContent content) {
    final effects = [
      for (final effect in SoundEffect.shownInSheet)
        if (effect.amountIn(content.effects) != 0) effect,
    ];
    final isLong = effects.length > _mostNames;
    return [
      ..._partsOf(content.speedPitch, isLong ? const [] : effects),
      if (isLong) _l10n.effectsCount(effects.length),
    ].join(_separator);
  }

  List<String> _partsOf(SoundSpeedPitch speedPitch, List<SoundEffect> effects) {
    final format = SpeedPitchFormat(_l10n);
    return [
      // A pitch that follows the speed is not named: the speed says it.
      if (speedPitch.speed case final speed?) _l10n.effectsSpeedOn(format.speed(speed)),
      if (speedPitch.pitchSemitones case final pitch?) _l10n.effectsPitchOn(format.pitch(pitch)),
      for (final effect in effects) nameOf(effect),
    ];
  }

  /// Under "Speed and pitch" while the sound sets what is heard there, [playing]: a change there
  /// changes the sound. Null when it sets neither. [pickedName] is null for a changed sound.
  String? setBySound(SoundSpeedPitch playing, {required String? pickedName}) {
    if (playing.isNone) return null;
    final what = switch (playing) {
      SoundSpeedPitch(speed: _?, pitchSemitones: _?) => 'both',
      SoundSpeedPitch(speed: _?) => 'speed',
      _ => 'pitch',
    };
    return pickedName == null
        ? _l10n.speedPitchSetByEffects(what)
        : _l10n.speedPitchSetBySound(what, pickedName);
  }
}
