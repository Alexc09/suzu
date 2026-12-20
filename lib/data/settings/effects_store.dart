import '../sound/effects_state.dart';
import '../sound/own_sound.dart';
import '../sound/own_sounds_codec.dart';
import '../sound/sound_effect.dart';
import 'key_value_settings.dart';

/// What the sheet "EQ & FX" remembers besides the effects themselves, which the playback service
/// keeps, and the speed and pitch (`SpeedPitchStore`): Your sounds, the picked sound or the one it was
/// changed from, and what a tap on a tile that is off goes back to.
class EffectsStore {
  EffectsStore(this._settings);

  final KeyValueSettings _settings;

  static const String pickedKey = 'effects.readyMade';
  static const String startedFromKey = 'effects.startedFrom';
  static const String ownSoundsKey = 'effects.ownSounds';
  static const String lastAmountsKey = 'effects.lastAmounts';
  static const String lastSpeedKey = 'effects.lastSpeed';
  static const String lastPitchKey = 'effects.lastPitchSemitones';

  /// A state without the effects. Missing keys (an older version, an older backup) are nothing yet.
  Future<EffectsState> read() async {
    final picked = await _settings.read(pickedKey);
    final startedFrom = await _settings.read(startedFromKey);
    final amounts = await _settings.read(lastAmountsKey);
    final speed = await _settings.read(lastSpeedKey);
    final pitch = await _settings.read(lastPitchKey);
    return EffectsState(
      pickedId: picked is String ? picked : null,
      startedFromId: picked is! String && startedFrom is String ? startedFrom : null,
      lastAmounts: {
        if (amounts is Map)
          for (final effect in SoundEffect.values)
            if (amounts[effect.name] case final int amount when amount != 0) effect: amount,
      },
      lastSpeed: speed is num && speed > 0 ? speed.toDouble() : null,
      lastPitchSemitones: pitch is num ? pitch.toDouble() : null,
    );
  }

  Future<OwnSounds> readOwnSounds() async =>
      ownSoundsFromJson(await _settings.read(ownSoundsKey)) ?? const OwnSounds();

  /// [ownSounds] when they changed, in the same write: the app can be closed at any moment, and the
  /// picked sound must be one that is there.
  Future<void> save(EffectsState state, {OwnSounds? ownSounds}) => _settings.writeAll({
    if (ownSounds != null) ownSoundsKey: ownSoundsToJson(ownSounds),
    pickedKey: state.pickedId,
    startedFromKey: state.startedFromId,
    lastAmountsKey: state.lastAmounts.isEmpty
        ? null
        : {for (final MapEntry(:key, :value) in state.lastAmounts.entries) key.name: value},
    lastSpeedKey: state.lastSpeed,
    lastPitchKey: state.lastPitchSemitones,
  });
}
