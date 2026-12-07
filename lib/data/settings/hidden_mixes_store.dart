import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../logic/hidden_mixes.dart';
import '../logic/sound_mixes.dart';
import 'key_value_settings.dart';
import 'settings_providers.dart';

/// The sound mixes the user hid from Home ([hiddenMixCode]), oldest first. Kept across restarts
/// and in backups, like the other settings.
class HiddenMixesNotifier extends AsyncNotifier<List<String>> {
  static const String settingsKey = 'home.hiddenMixes';

  @override
  Future<List<String>> build() async =>
      stringListOf(await ref.watch(keyValueSettingsProvider).read(settingsKey));

  /// Hides [mix] from Home and returns its code, for [showAgain] (Undo).
  Future<String> hide(SoundMix mix) async {
    final code = hiddenMixCode(mix);
    await hideAgain(code);
    return code;
  }

  Future<void> hideAgain(String code) async {
    final codes = await future;
    if (!codes.contains(code)) await _save([...codes, code]);
  }

  Future<void> showAgain(String code) async => _save([
    for (final hidden in await future)
      if (hidden != code) hidden,
  ]);

  Future<void> _save(List<String> codes) {
    state = AsyncData(codes);
    return ref.read(keyValueSettingsProvider).write(settingsKey, codes);
  }
}

final hiddenMixesProvider = AsyncNotifierProvider<HiddenMixesNotifier, List<String>>(
  HiddenMixesNotifier.new,
);
