import 'package:drift/drift.dart';

import '../../platform/models.dart' show ChordModel;
import '../database/app_database.dart';
import '../database/tables.dart';

part 'chord_queries.g.dart';

/// The saved chords of the songs.
@DriftAccessor(tables: [SongChordResults, SongChordPicks])
class ChordQueries extends DatabaseAccessor<AppDatabase> with _$ChordQueriesMixin {
  ChordQueries(super.attachedDatabase);

  Stream<SongChordsRow?> watch(int songId, ChordModel model) => (select(
    songChordResults,
  )..where((row) => row.songId.equals(songId) & row.model.equalsValue(model))).watchSingleOrNull();

  Future<void> save(SongChordResultsCompanion row) => saveAll([row]);

  /// Replaces the songs' earlier results of the same model.
  Future<void> saveAll(List<SongChordResultsCompanion> rows) =>
      batch((batch) => batch.insertAll(songChordResults, rows, mode: InsertMode.insertOrReplace));

  /// What was worked out from the chords (`song_progression_results`) goes with them.
  Future<void> deleteOf(int songId) =>
      (delete(songChordResults)..where((row) => row.songId.equals(songId))).go();

  Stream<ChordModel?> watchPick(int songId) =>
      (select(songChordPicks)..where((row) => row.songId.equals(songId)))
          .map((row) => row.model)
          .watchSingleOrNull();

  Future<ChordModel?> pickOf(int songId) =>
      (select(songChordPicks)..where((row) => row.songId.equals(songId)))
          .map((row) => row.model)
          .getSingleOrNull();

  Future<void> savePick(int songId, ChordModel model) => into(
    songChordPicks,
  ).insertOnConflictUpdate(SongChordPicksCompanion.insert(songId: Value(songId), model: model));
}
