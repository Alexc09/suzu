import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../platform/providers.dart';
import '../../platform/sound_service.dart';

/// Gives the playback service every song's measured loudness, for loudness levelling: at the
/// start, and when an analysis changes one. The player keeps its own copy by MediaStore id, which
/// the analysis and a restore fill in; when Android gives a song a new MediaStore id, the database
/// keeps the song's loudness but the player's copy does not have it under the new id, and nothing
/// measures the song again. A loudness that is gone from the database (a trimmed song, or an id
/// that Android may give to another song) goes from the player too. Only values that differ from the
/// last ones sent go over.
class SongLoudnessSync {
  SongLoudnessSync(this._db, this._sound);

  final AppDatabase _db;
  final SoundService _sound;
  Map<int, double> _sent = const {};
  Future<void>? _sending;
  bool _isChanged = false;

  /// Done when the player has what the database held at the time of the call.
  Future<void> send() {
    _isChanged = true;
    return _sending ??= _send();
  }

  Future<void> _send() async {
    try {
      while (_isChanged) {
        _isChanged = false;
        final loudness = await _db.analysisQueries.presentLoudnessByMediaStoreId();
        final changed = <int, double?>{
          for (final id in _sent.keys)
            if (!loudness.containsKey(id)) id: null,
          for (final MapEntry(key: id, value: lufs) in loudness.entries)
            if (_sent[id] != lufs) id: lufs,
        };
        if (changed.isEmpty) continue;
        await _sound.saveMeasuredLoudness(changed);
        _sent = loudness;
      }
    } on PlatformException catch (error) {
      // Those songs play at the assumed loudness; the next change or start sends them again.
      debugPrint('Song loudness not sent to the player: $error');
    } finally {
      _sending = null;
    }
  }
}

/// Read once by the main shell.
final songLoudnessSyncProvider = Provider<SongLoudnessSync>((ref) {
  final db = ref.watch(databaseProvider);
  final sync = SongLoudnessSync(db, ref.watch(soundServiceProvider));
  final changes = db
      .tableUpdates(TableUpdateQuery.onAllTables([db.songs, db.songAnalysis]))
      .listen((_) => unawaited(sync.send()));
  ref.onDispose(changes.cancel);
  unawaited(sync.send());
  return sync;
});
