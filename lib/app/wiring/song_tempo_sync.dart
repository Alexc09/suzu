import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart' show debugPrint, mapEquals;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/config/tuning.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../platform/providers.dart';
import '../../platform/sound_service.dart';

/// Gives the playback service every song's BPM (the analysis' or the user's own; none for a long
/// mix, which has no single tempo), for the delay
/// effect: at the start, and when an analysis or a correction changes one, or when Android gives a
/// song a new MediaStore id (the player keeps its copy by that id).
class SongTempoSync {
  SongTempoSync(this._db, this._sound, this._longMixes);

  final AppDatabase _db;
  final SoundService _sound;
  final LongMixTuning _longMixes;
  Map<int, double>? _sent;
  bool _isSending = false;
  bool _isChanged = false;

  Future<void> send() async {
    _isChanged = true;
    if (_isSending) return;
    _isSending = true;
    try {
      while (_isChanged) {
        _isChanged = false;
        final tempos = await _db.analysisQueries.presentBpmByMediaStoreId(_longMixes);
        if (mapEquals(tempos, _sent)) continue;
        await _sound.replaceSongTempos(tempos);
        _sent = tempos;
      }
    } on PlatformException catch (error) {
      // The delay then uses its usual time; the next change or start sends them again.
      debugPrint('Song tempos not sent to the player: $error');
    } finally {
      _isSending = false;
    }
  }
}

/// Read once by the main shell.
final songTempoSyncProvider = Provider<SongTempoSync>((ref) {
  final db = ref.watch(databaseProvider);
  final sync = SongTempoSync(
    db,
    ref.watch(soundServiceProvider),
    ref.watch(tuningProvider).longMixes,
  );
  final changes = db
      .tableUpdates(TableUpdateQuery.onAllTables([db.songs, db.songAnalysis, db.labelFixes]))
      .listen((_) => unawaited(sync.send()));
  ref.onDispose(changes.cancel);
  unawaited(sync.send());
  return sync;
});
