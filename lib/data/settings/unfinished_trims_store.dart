import 'package:flutter/foundation.dart' show debugPrint;

import 'key_value_settings.dart';

/// Trims whose file may be cut while the library does not know it yet: each song's path and the
/// length it gets. A note is made before the cut and goes once the library has the new length, so
/// one that a scan finds means that the app was closed in between. Paths differ per phone, so a
/// backup must not hold [notesKey].
class UnfinishedTrimsStore {
  UnfinishedTrimsStore(this._settings);

  final KeyValueSettings _settings;

  static const String notesKey = 'trimSong.unfinished';

  /// The new length in milliseconds by path.
  Future<Map<String, int>> read() async {
    final value = await _settings.read(notesKey);
    return {
      if (value is Map)
        for (final MapEntry(:key, :value) in value.entries)
          if (key is String && value is int) key: value,
    };
  }

  /// Notes the new length of the song at [path] (null: takes the note away). Returns the one that
  /// was there.
  Future<int?> note(String path, int? lengthMs) async {
    final notes = await read();
    final earlierMs = notes[path];
    if (earlierMs == lengthMs) return earlierMs;
    lengthMs == null ? notes.remove(path) : notes[path] = lengthMs;
    try {
      await _settings.write(notesKey, notes.isEmpty ? null : notes);
    } on Exception catch (error) {
      // Storage full: a trim or a scan must not fail for its note.
      debugPrint('Could not save the note of a trim: $error');
    }
    return earlierMs;
  }
}
