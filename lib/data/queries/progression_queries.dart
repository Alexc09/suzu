import 'dart:convert';

import 'package:drift/drift.dart';

import '../../platform/models.dart' show ChordModel;
import '../chords/chords_repository.dart' show isChordResultUsable;
import '../chords/library_progressions.dart';
import '../database/app_database.dart';

/// The stored progressions of the songs' chords.
extension ProgressionQueries on AppDatabase {
  /// Every chord result the app can show, of the songs whose files are on the phone, in the order of
  /// the songs. Without the chords themselves, which are long. Names worked out with other rules than
  /// [rulesKey] are there too, but not ready.
  Future<List<SavedProgressions>> savedProgressions(String rulesKey) async =>
      _savedProgressionsOf(await _savedProgressionRows().get(), rulesKey);

  /// [savedProgressions], again after each change of songs, chords, picks or names.
  Stream<List<SavedProgressions>> watchSavedProgressions(String rulesKey) =>
      _savedProgressionRows().watch().map((rows) => _savedProgressionsOf(rows, rulesKey));

  JoinedSelectStatement<HasResultSet, dynamic> _savedProgressionRows() {
    final chords = songChordResults;
    final progressions = songProgressionResults;
    return selectOnly(chords).join([
        innerJoin(songs, songs.id.equalsExp(chords.songId), useColumns: false),
        leftOuterJoin(
          progressions,
          progressions.songId.equalsExp(chords.songId) & progressions.model.equalsExp(chords.model),
          useColumns: false,
        ),
        leftOuterJoin(
          songChordPicks,
          songChordPicks.songId.equalsExp(chords.songId),
          useColumns: false,
        ),
      ])
      ..addColumns([
        chords.songId,
        chords.model,
        chords.modelVersion,
        chords.songDurationMs,
        songs.durationMs,
        songChordPicks.model,
        progressions.rulesKey,
        progressions.namesJson,
      ])
      ..where(songs.isMissing.equals(false))
      ..orderBy([OrderingTerm(expression: chords.songId), OrderingTerm(expression: chords.model)]);
  }

  List<SavedProgressions> _savedProgressionsOf(List<TypedResult> rows, String rulesKey) {
    final chords = songChordResults;
    final progressions = songProgressionResults;
    return [
      for (final row in rows)
        if (isChordResultUsable(
          row.readWithConverter<ChordModel, String>(chords.model)!,
          modelVersion: row.read(chords.modelVersion)!,
          analysedDurationMs: row.read(chords.songDurationMs)!,
          songDurationMs: row.read(songs.durationMs)!,
        ))
          (
            songId: row.read(chords.songId)!,
            model: row.readWithConverter<ChordModel, String>(chords.model)!,
            pick: row.readWithConverter<ChordModel?, String>(songChordPicks.model),
            isReady: row.read(progressions.rulesKey) == rulesKey,
            names: _namesOf(row.read(progressions.namesJson)),
          ),
    ];
  }

  static Set<String>? _namesOf(String? json) =>
      json == null ? null : (jsonDecode(json) as List<Object?>).cast<String>().toSet();

  /// The saved chords of [songIds], of both models.
  Future<List<SavedChordsText>> savedChordTexts(List<int> songIds) async => [
    for (final row in await (select(
      songChordResults,
    )..where((row) => row.songId.isIn(songIds))).get())
      (
        songId: row.songId,
        model: row.model,
        songDurationMs: row.songDurationMs,
        chordsJson: row.chordsJson,
      ),
  ];

  /// Saves the names worked out from each of [chords]. Leaves out chords that were replaced or deleted
  /// in the meantime: their names are worked out next.
  Future<void> saveProgressions(
    List<(SavedChordsText chords, Set<String>? names)> found,
    String rulesKey,
  ) => transaction(() async {
    final saved = {
      for (final chords in await savedChordTexts([for (final (chords, _) in found) chords.songId]))
        chords,
    };
    await batch(
      (batch) => batch.insertAllOnConflictUpdate(songProgressionResults, [
        for (final (chords, names) in found)
          if (saved.contains(chords))
            SongProgressionResultsCompanion.insert(
              songId: chords.songId,
              model: chords.model,
              rulesKey: rulesKey,
              namesJson: Value(names == null ? null : jsonEncode(names.toList())),
            ),
      ]),
    );
  });
}
