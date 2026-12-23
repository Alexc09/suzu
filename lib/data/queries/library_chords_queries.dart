import 'package:drift/drift.dart';

import '../../platform/models.dart' show ChordModel;
import '../chords/chords_repository.dart' show isChordResultUsable;
import '../database/app_database.dart';

/// One song on the phone, and the models whose chords it has.
typedef SongWithChordModels = ({int mediaStoreId, int durationMs, Set<ChordModel> models});

/// Which songs have chords, for the run over all songs.
extension LibraryChordsQueries on AppDatabase {
  /// Without the chords themselves, which are long.
  Future<List<SongWithChordModels>> songsWithChordModels() async =>
      _songsOf(await _songRows().get());

  /// [songsWithChordModels], again after each change of songs or chords.
  Stream<List<SongWithChordModels>> watchSongsWithChordModels() =>
      _songRows().watch().map(_songsOf);

  JoinedSelectStatement<HasResultSet, dynamic> _songRows() {
    final chords = songChordResults;
    return selectOnly(
        songs,
      ).join([leftOuterJoin(chords, chords.songId.equalsExp(songs.id), useColumns: false)])
      ..addColumns([
        songs.id,
        songs.mediaStoreId,
        songs.durationMs,
        chords.model,
        chords.modelVersion,
        chords.songDurationMs,
      ])
      ..where(songs.isMissing.equals(false))
      ..orderBy([OrderingTerm(expression: songs.id)]);
  }

  List<SongWithChordModels> _songsOf(List<TypedResult> rows) {
    final byId = <int, SongWithChordModels>{};
    for (final row in rows) {
      final durationMs = row.read(songs.durationMs)!;
      final song = byId.putIfAbsent(
        row.read(songs.id)!,
        () => (mediaStoreId: row.read(songs.mediaStoreId)!, durationMs: durationMs, models: {}),
      );
      final model = row.readWithConverter<ChordModel?, String>(songChordResults.model);
      if (model != null &&
          isChordResultUsable(
            model,
            modelVersion: row.read(songChordResults.modelVersion)!,
            analysedDurationMs: row.read(songChordResults.songDurationMs)!,
            songDurationMs: durationMs,
          )) {
        song.models.add(model);
      }
    }
    return byId.values.toList();
  }

  /// The songs' ids by MediaStore id; songs that are gone are left out.
  Future<Map<int, int>> songIdsByMediaStoreId(List<int> mediaStoreIds) async {
    final query = selectOnly(songs)
      ..addColumns([songs.id, songs.mediaStoreId])
      ..where(songs.mediaStoreId.isIn(mediaStoreIds) & songs.isMissing.equals(false));
    return {
      for (final row in await query.get()) row.read(songs.mediaStoreId)!: row.read(songs.id)!,
    };
  }
}
