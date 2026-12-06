import 'key_value_settings.dart';

/// Keeps whether the Sound page last showed its Advanced equalizer view (review R2-E09), so the
/// next visit opens on the same view. Like the Songs tab's sort, it is a backed-up choice.
class SoundViewStore {
  SoundViewStore(this._settings);

  final KeyValueSettings _settings;

  static const String isAdvancedKey = 'sound.advancedView';

  /// False (Simple) when nothing is saved or the value is damaged.
  Future<bool> readIsAdvanced() async => await _settings.read(isAdvancedKey) == true;

  Future<void> saveIsAdvanced(bool isAdvanced) => _settings.write(isAdvancedKey, isAdvanced);
}
