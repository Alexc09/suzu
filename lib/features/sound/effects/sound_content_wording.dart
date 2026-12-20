import '../../../core/l10n/app_localizations.dart';
import '../../../core/speed_pitch/speed_pitch_format.dart';
import '../../../data/config/tuning.dart';
import '../../../data/playback/speed_pitch.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../platform/models.dart';
import '../../../shared/effects/effects_wording.dart';
import 'effect_settings_wording.dart';
import 'tile_room.dart';

/// "Reverb" and "40% · Hall · Decay 3 s".
typedef ContentLine = ({String name, String detail});

/// "In this sound": the speed and pitch as their tiles say them, then each effect that is on.
class SoundContentWording {
  SoundContentWording(this._l10n, this._tuning);

  final AppLocalizations _l10n;
  final EffectsTuning _tuning;

  static const String _between = ' · ';
  static const String _betweenSettings = ', ';
  static final RegExp _spaceBeforeUnit = RegExp(r'(?<=\d) (?=[a-zA-Z×%])');
  static const String _unbreakableSpace = '\u00a0';

  List<ContentLine> linesOf(SoundContent content) {
    final format = SpeedPitchFormat(_l10n);
    final SoundSpeedPitch(:speed, :pitchSemitones, :pitchFollowsSpeed) = content.speedPitch;
    return [
      if (speed != null)
        _line(_l10n.speedPitchSpeed, [
          format.speed(speed),
          if (pitchFollowsSpeed) _l10n.speedPitchFollowsSpeed,
        ]),
      if (pitchSemitones != null) _line(_l10n.speedPitchPitch, [format.pitch(pitchSemitones)]),
      for (final effect in SoundEffect.shownInSheet)
        if (effect.amountIn(content.effects) != 0) _effectLine(effect, content.effects),
    ];
  }

  ContentLine _line(String name, List<String> parts) => (
    name: name,
    // "3 kHz" never breaks.
    detail: [
      for (final part in parts) part.replaceAll(_spaceBeforeUnit, _unbreakableSpace),
    ].join(_between),
  );

  ContentLine _effectLine(SoundEffect effect, SoundEffects effects) {
    final wording = EffectsWording(_l10n);
    final settings = [
      for (final setting in effect.settings)
        if (effects.settings[setting] case final value?) _setting(setting, value),
    ];
    return _line(wording.nameOf(effect), [
      wording.amount(effect, effect.amountIn(effects), filterType: filterTypeOf(effects, _tuning)),
      if (effect == SoundEffect.reverb) _room(effects.room),
      if (settings.isNotEmpty) settings.join(_betweenSettings),
    ]);
  }

  String _setting(EffectSetting setting, double value) {
    final wording = EffectSettingWording(_l10n);
    final shown = EffectSettingWording.kindOf(setting) == EffectSettingKind.toggle
        ? (value == 0 ? _l10n.effectsKnobOff : _l10n.effectsKnobOn)
        : wording.valueOf(setting, value);
    return '${wording.nameOf(setting)} $shown';
  }

  String _room(ReverbRoom room) => switch (room) {
    ReverbRoom.smallRoom => _l10n.effectsSmallRoom,
    ReverbRoom.stage => _l10n.effectsStage,
    ReverbRoom.hall => _l10n.effectsHall,
  };
}
