import 'dart:math';

import 'package:drift/drift.dart';

import '../backup/backup_analysis.dart';
import '../backup/backup_document.dart';
import '../database/app_database.dart';
import 'unusable_tempo_keys.dart';

/// Songs read or written at once: each brings about 7 KB, and the screen gets its turn in between.
const int _songsPerStep = 250;

/// The AI results in a backup: read for a new one, filled in by a restore.
extension BackupAnalysisQueries on AppDatabase {
  /// The results of the songs whose files are on the phone, at most [maxSongs], a step at a time:
  /// those of a big library don't fit in memory together. No step is empty.
  Stream<List<BackupSongAnalysis>> readBackupAnalysis({required int maxSongs}) async* {
    var lastSongId = 0;
    var songsRead = 0;
    while (songsRead < maxSongs) {
      final query = select(songAnalysis).join([
        innerJoin(songs, songs.id.equalsExp(songAnalysis.songId)),
      ])
        ..where(songs.isMissing.equals(false) & songAnalysis.songId.isBiggerThanValue(lastSongId))
        ..orderBy([OrderingTerm(expression: songAnalysis.songId)])
        ..limit(min(_songsPerStep, maxSongs - songsRead));
      final rows = await query.get();
      if (rows.isEmpty) break;
      final step = [
        for (final row in rows)
          BackupSongAnalysis(
            song: _songKeyOf(row.readTable(songs)),
            result: row.readTable(songAnalysis),
          ),
      ];
      lastSongId = step.last.result.songId;
      songsRead += step.length;
      yield step;
    }
  }

  static BackupSongKey _songKeyOf(Song song) => BackupSongKey(
    path: song.path,
    relativePath: song.relativePath,
    fileName: song.fileName,
    title: song.title,
    artist: song.artist,
    album: song.album,
    durationMs: song.durationMs,
  );

  /// MediaStore ids, by song id, of the songs whose files are on the phone and that have no results.
  Future<Map<int, int>> presentSongsWithoutAnalysis() async {
    final query =
        selectOnly(songs).join([
            leftOuterJoin(
              songAnalysis,
              songAnalysis.songId.equalsExp(songs.id),
              useColumns: false,
            ),
          ])
          ..addColumns([songs.id, songs.mediaStoreId])
          ..where(songs.isMissing.equals(false) & songAnalysis.songId.isNull());
    return {
      for (final row in await query.get()) row.read(songs.id)!: row.read(songs.mediaStoreId)!,
    };
  }

  /// Adds [results] in one transaction. A song that has results by now (the analysis job saved them
  /// meanwhile) keeps its own.
  Future<void> addMissingAnalysis(List<SongAnalysisRow> results) => transaction(() async {
    for (var start = 0; start < results.length; start += _songsPerStep) {
      final step = results.sublist(start, min(start + _songsPerStep, results.length));
      await batch(
        (batch) => batch.insertAll(songAnalysis, step, mode: InsertMode.insertOrIgnore),
      );
    }
    await clearUnusableTempoKeys(this);
  });
}
