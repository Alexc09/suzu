import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'key_value_settings.dart';
import 'settings_providers.dart';

/// The phone brand the user picked in the battery helper, kept across restarts. Null means
/// "the brand this phone reports".
class BatteryHelperStore {
  BatteryHelperStore(this._settings);

  final KeyValueSettings _settings;

  static const String pickedMakerKey = 'batteryHelper.pickedMaker';

  /// The picked brand's name (`PhoneMaker.name`), or null when none is picked or it is damaged.
  Future<String?> readPickedMaker() async {
    final value = await _settings.read(pickedMakerKey);
    return value is String ? value : null;
  }

  Future<void> savePickedMaker(String makerName) =>
      _settings.write(pickedMakerKey, makerName);
}

final batteryHelperStoreProvider = Provider<BatteryHelperStore>(
  (ref) => BatteryHelperStore(ref.watch(keyValueSettingsProvider)),
);
