import '../sound/effects_state.dart';
import '../sound/sound_effect.dart';
import 'key_value_settings.dart';

/// What the sheet "EQ & FX" remembers besides the effects themselves, which the playback service
/// keeps, and the speed and pitch (`SpeedPitchStore`): the picked ready-made sound, and what a tap on
/// a tile that is off goes back to.
class EffectsStore {
  EffectsStore(this._settings);

  final KeyValueSettings _settings;

  static const String pickedKey = 'effects.readyMade';
  static const String lastAmountsKey = 'effects.lastAmounts';
  static const String lastSpeedKey = 'effects.lastSpeed';
  static const String lastPitchKey = 'effects.lastPitchSemitones';

  /// A state without the effects. Missing keys (an older version, an older backup) are nothing yet.
  Future<EffectsState> read() async {
    final picked = await _settings.read(pickedKey);
    final amounts = await _settings.read(lastAmountsKey);
    final speed = await _settings.read(lastSpeedKey);
    final pitch = await _settings.read(lastPitchKey);
    return EffectsState(
      pickedId: picked is String ? picked : null,
      lastAmounts: {
        if (amounts is Map)
          for (final effect in SoundEffect.values)
            if (amounts[effect.name] case final int amount when amount != 0) effect: amount,
      },
      lastSpeed: speed is num && speed > 0 ? speed.toDouble() : null,
      lastPitchSemitones: pitch is num ? pitch.toDouble() : null,
    );
  }

  Future<void> save(EffectsState state) => _settings.writeAll({
    pickedKey: state.pickedId,
    lastAmountsKey: state.lastAmounts.isEmpty
        ? null
        : {for (final MapEntry(:key, :value) in state.lastAmounts.entries) key.name: value},
    lastSpeedKey: state.lastSpeed,
    lastPitchKey: state.lastPitchSemitones,
  });
}
