import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show listEquals;

import '../../platform/models.dart' show ChordModel;
import '../chords/chords_repository.dart' show usableChordResultSql;
import '../chords/library_progressions.dart';
import '../database/app_database.dart';

/// As SQLite gives them: equal text means that nothing changed, so nothing is taken apart.
typedef _SongGroup = ({String? namesJson, bool isReady, String songIds});

/// The saved chords that the app can show, of the songs whose files are on the phone.
final String _usableChords =
    'song_chord_results AS r JOIN songs AS s '
    'ON s.id = r.song_id AND s.is_missing = 0 AND ${usableChordResultSql(result: 'r', song: 's')}';

/// `shown(song_id, model)`: the chords each song shows, of its own pick, else of the setting (`?1`),
/// else of the other model (as `SongChordChoice.shown`).
final String _withShown =
    'WITH usable AS (SELECT r.song_id, r.model, coalesce(p.model, ?1) AS wanted '
    'FROM $_usableChords LEFT JOIN song_chord_picks AS p ON p.song_id = r.song_id), '
    'shown AS (SELECT song_id, CASE WHEN max(model = wanted) THEN wanted ELSE min(model) END AS model '
    'FROM usable GROUP BY song_id)';

/// The names saved for the chords in `shown`; `is_ready`: worked out with today's rules (`?2`).
const String _shownWithNames =
    'shown LEFT JOIN song_progression_results AS n '
    'ON n.song_id = shown.song_id AND n.model = shown.model';

/// The stored progressions of the songs' chords. SQLite groups the songs in its own isolate, so that
/// only a few rows come to the main one, however many songs there are.
extension ProgressionQueries on AppDatabase {
  /// The songs with chords, by the progressions they have. [setting]: the chords a song without its
  /// own pick shows. Names worked out with other rules than [rulesKey] are there too, but not ready.
  Future<List<SongsWithProgressions>> songsByProgressions(
    ChordModel setting,
    String rulesKey,
  ) async => _songsOf(await _songGroups(setting, rulesKey).get(), {});

  /// [songsByProgressions], again after each change of songs, chords, picks or names that changes it.
  Stream<List<SongsWithProgressions>> watchSongsByProgressions(
    ChordModel setting,
    String rulesKey,
  ) {
    // Most songs keep theirs from one read to the next.
    var namesByJson = <String, Set<String>>{};
    return _songGroups(setting, rulesKey).watch().distinct(listEquals).map((groups) {
      final songs = _songsOf(groups, namesByJson);
      namesByJson = {
        for (final (index, group) in groups.indexed) ?group.namesJson: ?songs[index].names,
      };
      return songs;
    });
  }

  Selectable<_SongGroup> _songGroups(ChordModel setting, String rulesKey) =>
      _select(
        '$_withShown SELECT n.names_json, n.rules_key IS ?2 AS is_ready, '
        'group_concat(shown.song_id) AS song_ids FROM $_shownWithNames GROUP BY 1, 2',
        [setting.name, rulesKey],
      ).map(
        (row) => (
          namesJson: row.read<String?>('names_json'),
          isReady: row.read<bool>('is_ready'),
          songIds: row.read<String>('song_ids'),
        ),
      );

  static List<SongsWithProgressions> _songsOf(
    List<_SongGroup> groups,
    Map<String, Set<String>> known,
  ) => [
    for (final group in groups)
      (
        songIds: _idsOf(group.songIds),
        names: switch (group.namesJson) {
          null => null,
          final json => known[json] ?? _namesOf(json),
        },
        isReady: group.isReady,
      ),
  ];

  /// The ids of all progressions that the songs' shown chords have, also those of older rules, and
  /// whether a song still waits for its own; again when that changes.
  Stream<DetectedProgressions> watchDetectedProgressions(ChordModel setting, String rulesKey) =>
      _select(
            '$_withShown, found AS MATERIALIZED '
            '(SELECT DISTINCT n.names_json, n.rules_key IS ?2 AS is_ready FROM $_shownWithNames) '
            'SELECT (SELECT json_group_array(id) FROM '
            '(SELECT DISTINCT value AS id FROM found, json_each(found.names_json) ORDER BY 1)) AS ids, '
            'EXISTS (SELECT 1 FROM found WHERE NOT is_ready) AS has_waiting_songs',
            [setting.name, rulesKey],
          )
          .map((row) => (row.read<String>('ids'), row.read<bool>('has_waiting_songs')))
          .watchSingle()
          .distinct()
          .map((read) => (ids: _namesOf(read.$1), hasWaitingSongs: read.$2));

  /// The songs of each model's chords that songs show.
  Future<Map<ChordModel, List<int>>> songIdsByShownModel(ChordModel setting) async => {
    for (final row in await _select(
      '$_withShown SELECT model, group_concat(song_id) AS song_ids FROM shown GROUP BY model',
      [setting.name],
    ).get())
      ChordModel.values.byName(row.read<String>('model')): _idsOf(row.read<String>('song_ids')),
  };

  /// The first [limit] songs after [afterSongId], by id, with chords of either model whose names are
  /// not worked out with [rulesKey].
  Future<List<int>> songIdsToWorkOut(
    String rulesKey, {
    required int afterSongId,
    required int limit,
  }) => _select(
    'SELECT DISTINCT r.song_id FROM $_usableChords LEFT JOIN song_progression_results AS n '
    'ON n.song_id = r.song_id AND n.model = r.model '
    'WHERE n.rules_key IS NOT ?1 AND r.song_id > ?2 ORDER BY r.song_id LIMIT ?3',
    [rulesKey, afterSongId, limit],
  ).map((row) => row.read<int>('song_id')).get();

  Selectable<QueryRow> _select(String sql, List<Object> values) => customSelect(
    sql,
    variables: [for (final value in values) Variable(value)],
    readsFrom: {songs, songChordResults, songChordPicks, songProgressionResults},
  );

  static List<int> _idsOf(String joined) => [for (final id in joined.split(',')) int.parse(id)];

  static Set<String> _namesOf(String json) =>
      (jsonDecode(json) as List<Object?>).cast<String>().toSet();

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
