import 'dart:io';

import 'package:music_player/data/settings/settings_store.dart';

/// Refuses writes while [isFull], as `settings.json` on a full phone.
class FullSettingsStore extends InMemorySettingsStore {
  bool isFull = false;

  @override
  Future<void> write(Map<String, Object?> settings) async {
    if (isFull) throw const FileSystemException('writeFrom failed', 'settings.json');
    await super.write(settings);
  }
}
