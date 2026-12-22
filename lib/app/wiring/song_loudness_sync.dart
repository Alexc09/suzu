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
/// measures the song again. Only values that differ from the last ones sent go over. An id that no
/// longer has a loudness is forgotten there: Android may give it to another song.
class SongLoudnessSync {
  SongLoudnessSync(this._db, this._sound);

  final AppDatabase _db;
  final SoundService _sound;
  Map<int, double> _sent = const {};
  bool _isSending = false;
  bool _isChanged = false;

  Future<void> send() async {
    _isChanged = true;
    if (_isSending) return;
    _isSending = true;
    try {
      while (_isChanged) {
        _isChanged = false;
        final loudness = await _db.analysisQueries.presentLoudnessByMediaStoreId();
        final changed = {
          for (final MapEntry(key: id, value: lufs) in loudness.entries)
            if (_sent[id] != lufs) id: lufs,
          for (final id in _sent.keys)
            if (!loudness.containsKey(id)) id: forgottenLoudness,
        };
        if (changed.isEmpty) continue;
        await _sound.saveMeasuredLoudness(changed);
        _sent = loudness;
      }
    } on PlatformException catch (error) {
      // Those songs play at the assumed loudness; the next change or start sends them again.
      debugPrint('Song loudness not sent to the player: $error');
    } finally {
      _isSending = false;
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
