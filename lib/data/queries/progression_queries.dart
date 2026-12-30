import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show listEquals;

import '../../platform/models.dart' show ChordModel;
import '../chords/chords_repository.dart' show usableChordResultSql;
import '../chords/library_progressions.dart';
import '../database/app_database.dart';

/// As SQLite gives them: equal text means that nothing changed, so nothing is taken apart.
typedef _SongGroup = ({String? detailed, String? fast, bool isReady, String songIds});

/// The saved chords that the app can show, of the songs whose files are on the phone.
final String _usableChords =
    'song_chord_results AS r JOIN songs AS s '
    'ON s.id = r.song_id AND s.is_missing = 0 AND ${usableChordResultSql(result: 'r', song: 's')}';

/// `by_song(song_id, detailed, fast, is_ready)`: the names saved for each kind of a song's chords.
/// A song has the progressions of both, whichever it shows (user, 2026-12-31), as in Song info
/// (`songDetectedProgressionsProvider`). `is_ready`: all worked out with today's rules (`?1`).
final String _namesBySong =
    'WITH by_song AS (SELECT r.song_id, '
    "max(CASE r.model WHEN 'detailed' THEN n.names_json END) AS detailed, "
    "max(CASE r.model WHEN 'fast' THEN n.names_json END) AS fast, "
    'min(n.rules_key IS ?1) AS is_ready '
    'FROM $_usableChords LEFT JOIN song_progression_results AS n '
    'ON n.song_id = r.song_id AND n.model = r.model GROUP BY r.song_id)';

/// The stored progressions of the songs' chords. SQLite groups the songs in its own isolate, so that
/// only a few rows come to the main one, however many songs there are.
extension ProgressionQueries on AppDatabase {
  /// The songs with chords, by the progressions they have. Names worked out with other rules than
  /// [rulesKey] are there too, but not ready.
  Future<List<SongsWithProgressions>> songsByProgressions(String rulesKey) async =>
      _songsOf(await _songGroups(rulesKey).get(), {});

  /// [songsByProgressions], again after each change of songs, chords or names that changes it.
  Stream<List<SongsWithProgressions>> watchSongsByProgressions(String rulesKey) {
    // Most songs keep theirs from one read to the next.
    var known = <(String?, String?), Set<String>>{};
    return _songGroups(rulesKey).watch().distinct(listEquals).map((groups) {
      final songs = _songsOf(groups, known);
      known = {
        for (final (index, group) in groups.indexed)
          (group.detailed, group.fast): ?songs[index].names,
      };
      return songs;
    });
  }

  Selectable<_SongGroup> _songGroups(String rulesKey) =>
      _select(
        '$_namesBySong SELECT detailed, fast, is_ready, group_concat(song_id) AS song_ids '
        'FROM by_song GROUP BY 1, 2, 3',
        [rulesKey],
      ).map(
        (row) => (
          detailed: row.read<String?>('detailed'),
          fast: row.read<String?>('fast'),
          isReady: row.read<bool>('is_ready'),
          songIds: row.read<String>('song_ids'),
        ),
      );

  static List<SongsWithProgressions> _songsOf(
    List<_SongGroup> groups,
    Map<(String?, String?), Set<String>> known,
  ) => [
    for (final group in groups)
      (
        songIds: _idsOf(group.songIds),
        names: switch ((group.detailed, group.fast)) {
          (null, null) => null,
          final both => known[both] ?? {..._namesOf(both.$1), ..._namesOf(both.$2)},
        },
        isReady: group.isReady,
      ),
  ];

  /// The ids of all progressions that the songs' chords have, also those of older rules, and
  /// whether a song still waits for its own; again when that changes.
  Stream<DetectedProgressions> watchDetectedProgressions(String rulesKey) =>
      _select(
            'WITH found AS MATERIALIZED '
            '(SELECT DISTINCT n.names_json, n.rules_key IS ?1 AS is_ready FROM $_usableChords '
            'LEFT JOIN song_progression_results AS n '
            'ON n.song_id = r.song_id AND n.model = r.model) '
            'SELECT (SELECT json_group_array(id) FROM '
            '(SELECT DISTINCT value AS id FROM found, json_each(found.names_json) ORDER BY 1)) AS ids, '
            'EXISTS (SELECT 1 FROM found WHERE NOT is_ready) AS has_waiting_songs',
            [rulesKey],
          )
          .map((row) => (row.read<String>('ids'), row.read<bool>('has_waiting_songs')))
          .watchSingle()
          .distinct()
          .map((read) => (ids: _namesOf(read.$1), hasWaitingSongs: read.$2));

  /// The songs that have chords of each model.
  Future<Map<ChordModel, List<int>>> songIdsByModel() async => {
    for (final row in await _select(
      'SELECT r.model, group_concat(r.song_id) AS song_ids FROM $_usableChords GROUP BY r.model',
      const [],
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
    readsFrom: {songs, songChordResults, songProgressionResults},
  );

  static List<int> _idsOf(String joined) => [for (final id in joined.split(',')) int.parse(id)];

  static Set<String> _namesOf(String? json) =>
      json == null ? const {} : (jsonDecode(json) as List<Object?>).cast<String>().toSet();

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
