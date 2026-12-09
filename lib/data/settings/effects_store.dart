import '../sound/sound_effect.dart';
import 'key_value_settings.dart';

/// What the sheet "EQ & FX" remembers besides the effects themselves, which the playback service
/// keeps: the picked ready-made sound, and the last amounts of effects that are off.
class EffectsStore {
  EffectsStore(this._settings);

  final KeyValueSettings _settings;

  static const String pickedKey = 'effects.readyMade';
  static const String lastAmountsKey = 'effects.lastAmounts';

  Future<({String? pickedId, Map<SoundEffect, int> lastAmounts})> read() async {
    final picked = await _settings.read(pickedKey);
    final amounts = await _settings.read(lastAmountsKey);
    return (
      pickedId: picked is String ? picked : null,
      lastAmounts: {
        if (amounts is Map)
          for (final effect in SoundEffect.values)
            if (amounts[effect.name] case final int amount when amount != 0) effect: amount,
      },
    );
  }

  Future<void> save({required String? pickedId, required Map<SoundEffect, int> lastAmounts}) =>
      _settings.writeAll({
        pickedKey: pickedId,
        lastAmountsKey: lastAmounts.isEmpty
            ? null
            : {for (final MapEntry(:key, :value) in lastAmounts.entries) key.name: value},
      });
}
