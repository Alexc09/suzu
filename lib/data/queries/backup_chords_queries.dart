import 'dart:math';

import 'package:drift/drift.dart';

import '../../platform/models.dart' show ChordModel;
import '../backup/backup_chords.dart';
import '../backup/backup_document.dart';
import '../chords/chords_repository.dart' show isChordResultUsable;
import '../database/app_database.dart';

/// Songs read or written at once: each brings about 10 KB, and the screen gets its turn in between.
const int _songsPerStep = 250;

/// The saved chords in a backup: read for a new one, filled in by a restore.
extension BackupChordsQueries on AppDatabase {
  /// The chords the app would show, of the songs whose files are on the phone. Stops after
  /// [maxBytes] of them. A step at a time, as the AI results; no step is empty.
  Stream<List<BackupSongChords>> readBackupChords({required int maxBytes}) async* {
    final idQuery = selectOnly(songChordResults, distinct: true)
      ..addColumns([songChordResults.songId])
      ..orderBy([OrderingTerm(expression: songChordResults.songId)]);
    final songIds = [for (final row in await idQuery.get()) row.read(songChordResults.songId)!];
    var bytes = 0;
    for (var start = 0; start < songIds.length && bytes < maxBytes; start += _songsPerStep) {
      final step = songIds.sublist(start, min(start + _songsPerStep, songIds.length));
      final songRows = await (select(
        songs,
      )..where((song) => song.id.isIn(step) & song.isMissing.equals(false))).get();
      final resultRows = await (select(
        songChordResults,
      )..where((row) => row.songId.isIn(step))).get();
      final resultsBySongId = <int, List<SongChordsRow>>{};
      for (final row in resultRows) {
        resultsBySongId.putIfAbsent(row.songId, () => []).add(row);
      }
      final found = <BackupSongChords>[];
      for (final song in songRows) {
        final results = [
          for (final row in resultsBySongId[song.id] ?? const <SongChordsRow>[])
            if (isChordResultUsable(
              row.model,
              modelVersion: row.modelVersion,
              analysedDurationMs: row.songDurationMs,
              songDurationMs: song.durationMs,
            ))
              row,
        ];
        if (results.isEmpty) continue;
        bytes += results.fold(0, (sum, row) => sum + row.chordsJson.length);
        found.add(
          BackupSongChords(
            song: BackupSongKey(
              path: song.path,
              relativePath: song.relativePath,
              fileName: song.fileName,
              title: song.title,
              artist: song.artist,
              album: song.album,
              durationMs: song.durationMs,
            ),
            results: results,
          ),
        );
      }
      if (found.isNotEmpty) yield found;
    }
  }

  /// The songs whose files are on the phone and that have chords saved, of either model ("What a
  /// backup holds").
  Future<int> presentSongsWithChordsCount() async {
    final count = songChordResults.songId.count(distinct: true);
    final query =
        selectOnly(
            songChordResults,
          ).join([innerJoin(songs, songs.id.equalsExp(songChordResults.songId), useColumns: false)])
          ..addColumns([count])
          ..where(songs.isMissing.equals(false));
    return (await query.getSingle()).read(count) ?? 0;
  }

  /// Saves those of [results] that fit their song, in one transaction. A song that has chords of that
  /// model the app can show keeps its own. [songDurationMsById] says how long each song is now.
  /// Returns how many songs got chords ("What came back").
  Future<int> addMissingChords(List<SongChordsRow> results, Map<int, int> songDurationMsById) =>
      transaction(() async {
        bool isUsable(int songId, ChordModel model, int modelVersion, int analysedDurationMs) {
          final songDurationMs = songDurationMsById[songId];
          return songDurationMs != null &&
              isChordResultUsable(
                model,
                modelVersion: modelVersion,
                analysedDurationMs: analysedDurationMs,
                songDurationMs: songDurationMs,
              );
        }

        // Without the chords themselves, which are long.
        final savedQuery = selectOnly(songChordResults)
          ..addColumns([
            songChordResults.songId,
            songChordResults.model,
            songChordResults.modelVersion,
            songChordResults.songDurationMs,
          ]);
        final kept = <(int, ChordModel)>{};
        for (final row in await savedQuery.get()) {
          final songId = row.read(songChordResults.songId)!;
          final model = row.readWithConverter<ChordModel, String>(songChordResults.model)!;
          if (isUsable(
            songId,
            model,
            row.read(songChordResults.modelVersion)!,
            row.read(songChordResults.songDurationMs)!,
          )) {
            kept.add((songId, model));
          }
        }
        final added = [
          for (final row in results)
            if (!kept.contains((row.songId, row.model)) &&
                isUsable(row.songId, row.model, row.modelVersion, row.songDurationMs))
              row,
        ];
        for (var start = 0; start < added.length; start += _songsPerStep) {
          final step = added.sublist(start, min(start + _songsPerStep, added.length));
          await batch(
            (batch) => batch.insertAll(songChordResults, step, mode: InsertMode.insertOrReplace),
          );
        }
        return {for (final row in added) row.songId}.length;
      });
}
