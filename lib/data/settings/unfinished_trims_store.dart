import 'package:flutter/foundation.dart' show debugPrint;

import 'key_value_settings.dart';

/// The note of one trim: the length the cut file gets, whether Android only guesses this song's
/// length, so that the one it gives the cut file says nothing, and how much goes off the start that
/// the song's lyrics are not moved for yet.
typedef UnfinishedTrim = ({int lengthMs, bool isLengthGuessed, int cutStartMs});

/// Trims whose file may be cut while the library does not know it yet: each song's path and the
/// length it gets. A note is made before the cut and goes once the library has the new length, so
/// one that a scan finds means that the app was closed in between. Paths differ per phone, so a
/// backup must not hold [notesKey].
class UnfinishedTrimsStore {
  UnfinishedTrimsStore(this._settings);

  final KeyValueSettings _settings;

  static const String notesKey = 'trimSong.unfinished';

  static const String _lengthKey = 'lengthMs';
  static const String _guessedKey = 'isLengthGuessed';
  static const String _cutStartKey = 'cutStartMs';

  /// The notes by path.
  Future<Map<String, UnfinishedTrim>> read() async {
    final value = await _settings.read(notesKey);
    return {
      if (value is Map)
        for (final MapEntry(:key, :value) in value.entries)
          if (key is String) key: ?_fromJson(value),
    };
  }

  /// Notes [trim] of the song at [path] (null: takes the note away). Returns the one that was there.
  Future<UnfinishedTrim?> note(String path, UnfinishedTrim? trim) async {
    final notes = await read();
    final earlier = notes[path];
    if (earlier == trim) return earlier;
    trim == null ? notes.remove(path) : notes[path] = trim;
    final json = {for (final MapEntry(:key, :value) in notes.entries) key: _toJson(value)};
    try {
      await _settings.write(notesKey, json.isEmpty ? null : json);
    } on Exception catch (error) {
      // Storage full: a trim or a scan must not fail for its note.
      debugPrint('Could not save the note of a trim: $error');
    }
    return earlier;
  }

  /// Only the length when there is nothing else to say.
  static Object _toJson(UnfinishedTrim trim) => trim.isLengthGuessed || trim.cutStartMs > 0
      ? {
          _lengthKey: trim.lengthMs,
          if (trim.isLengthGuessed) _guessedKey: true,
          if (trim.cutStartMs > 0) _cutStartKey: trim.cutStartMs,
        }
      : trim.lengthMs;

  static UnfinishedTrim? _fromJson(Object? json) => switch (json) {
    final int lengthMs => (lengthMs: lengthMs, isLengthGuessed: false, cutStartMs: 0),
    {_lengthKey: final int lengthMs} => (
      lengthMs: lengthMs,
      isLengthGuessed: json[_guessedKey] == true,
      cutStartMs: switch (json[_cutStartKey]) {
        final int cutStartMs => cutStartMs,
        _ => 0,
      },
    ),
    _ => null,
  };
}
