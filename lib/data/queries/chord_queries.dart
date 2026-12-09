import 'package:drift/drift.dart';

import '../../platform/models.dart' show ChordModel;
import '../database/app_database.dart';
import '../database/tables.dart';

part 'chord_queries.g.dart';

/// The saved chords of the songs.
@DriftAccessor(tables: [SongChordResults])
class ChordQueries extends DatabaseAccessor<AppDatabase> with _$ChordQueriesMixin {
  ChordQueries(super.attachedDatabase);

  Stream<SongChordsRow?> watch(int songId, ChordModel model) => (select(
    songChordResults,
  )..where((row) => row.songId.equals(songId) & row.model.equalsValue(model))).watchSingleOrNull();

  /// Replaces the song's earlier result of the same model.
  Future<void> save(SongChordResultsCompanion row) =>
      into(songChordResults).insert(row, mode: InsertMode.insertOrReplace);
}
