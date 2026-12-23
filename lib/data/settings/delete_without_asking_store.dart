import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'key_value_settings.dart';
import 'settings_providers.dart';

/// The user's own choice for Settings › Library › Delete without asking. It counts only while
/// Android's "Media management" is on for the app: without that, Android asks anyway.
class DeleteWithoutAskingStore {
  DeleteWithoutAskingStore(this._settings);

  final KeyValueSettings _settings;

  static const String choiceKey = 'library.deleteWithoutAsking';

  /// True until the user switched it off: whoever turned on Media management before this choice
  /// existed did it to be asked no more.
  Future<bool> read() async => await _settings.read(choiceKey) != false;

  Future<void> save({required bool isOn}) => _settings.write(choiceKey, isOn);
}

final deleteWithoutAskingStoreProvider = Provider<DeleteWithoutAskingStore>(
  (ref) => DeleteWithoutAskingStore(ref.watch(keyValueSettingsProvider)),
);
