import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../logic/old_sound_tags.dart';
import '../queries/unusable_tempo_keys.dart';

/// The current schema version. Bump it with every schema change, add a step
/// below, dump the new schema (see `test/data/migrations/README.md`) and add
/// a migration test.
///
/// - 1: first schema.
/// - 2: Sound and Instrument scores in `song_analysis`, and the
///   `tag_family_fixes` table.
/// - 3: `song_analysis.language_version` and `tempo_key_version` (which
///   phone detector made the language and BPM/key).
/// - 4: `play_events.play_key` and its unique index (plays recorded by the playback service).
/// - 5: `song_analysis.loudness_lufs` and `loudness_version` (loudness measured on the phone).
/// - 6: the `smart_playlists` table.
/// - 7: moods replace the Sound tags: same tables, but Sound fixes and pins and the one-mood fixes
///   are rewritten as mood fixes and pins. (Smart playlist rules are read in the old form too.)
/// - 8: `sort_key` and `is_sort_descending` in `playlists` and `smart_playlists` (the sort of each
///   playlist's page).
/// - 9: the `song_chord_results` table.
/// - 10: the `song_chord_picks` table.
/// - 11: the `song_progression_results` table. It starts empty: the app fills it in the background.
/// - 12: same tables; tempos and keys the phone made up for silent songs are cleared.
/// - 13: `songs.guessed_duration_ms` (Android's own length of a file, where Suzu measured another).
/// - 14: the `own_progressions` table.
/// - 15: the `song_lyric_shifts` table.
/// - 16: the `song_notes` table.
const int currentSchemaVersion = 16;

/// Builds the migration strategy for [db].
///
/// Each version adds one `if (from < n)` step that is safe on a database
/// that already has part of the change.
MigrationStrategy buildMigrationStrategy(AppDatabase db) {
  return MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: (migrator, from, to) async {
      if (from > to) {
        throw StateError('Cannot downgrade the database from $from to $to.');
      }
      if (from < 2) await _addSoundAndInstruments(db, migrator);
      if (from < 3) await _addPartVersions(db, migrator);
      if (from < 4) await _addPlayKeys(db, migrator);
      if (from < 5) await _addLoudness(db, migrator);
      // createTable is CREATE TABLE IF NOT EXISTS, so this is safe when the table is there.
      if (from < 6) await migrator.createTable(db.smartPlaylists);
      if (from < 7) await _moveSoundTagsToMoods(db);
      if (from < 8) await _addPlaylistSorts(db, migrator);
      if (from < 9) await migrator.createTable(db.songChordResults);
      if (from < 10) await migrator.createTable(db.songChordPicks);
      if (from < 11) await migrator.createTable(db.songProgressionResults);
      if (from < 12) await clearUnusableTempoKeys(db);
      if (from < 13) await _addGuessedLength(db, migrator);
      if (from < 14) await migrator.createTable(db.ownProgressions);
      if (from < 15) await migrator.createTable(db.songLyricShifts);
      if (from < 16) await migrator.createTable(db.songNotes);
    },
    beforeOpen: (details) async {
      await db.customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

/// Version 2. Existing rows keep null scores (no Sound or Instrument tags)
/// until the next import: the scores only come from a tags file, so there
/// is nothing to backfill from.
Future<void> _addSoundAndInstruments(AppDatabase db, Migrator migrator) async {
  final analysis = db.songAnalysis;
  final existing = await _columnNames(db, analysis.actualTableName);
  for (final column in [
    analysis.soundParty,
    analysis.soundAcoustic,
    analysis.soundElectronic,
    analysis.instrumentScoresJson,
  ]) {
    if (!existing.contains(column.name)) {
      await migrator.addColumn(analysis, column);
    }
  }
  // drift's createTable is CREATE TABLE IF NOT EXISTS; its createIndex is not.
  await migrator.createTable(db.tagFamilyFixes);
  final index = db.tagFamilyFixesSong;
  if (!await _indexExists(db, index.entityName)) {
    await migrator.createIndex(index);
  }
}

/// Version 3. Existing rows get 0 ("not worked out on the phone"), so songs the phone analysed
/// before languages existed get a fill-in pass. Imported rows ignore these columns.
Future<void> _addPartVersions(AppDatabase db, Migrator migrator) async {
  final analysis = db.songAnalysis;
  final existing = await _columnNames(db, analysis.actualTableName);
  for (final column in [analysis.languageVersion, analysis.tempoKeyVersion]) {
    if (!existing.contains(column.name)) {
      await migrator.addColumn(analysis, column);
    }
  }
}

/// Version 4. Old plays keep a null key: they were saved once, straight from the player
/// events, so there is nothing to de-duplicate. SQLite allows many nulls in a unique index.
Future<void> _addPlayKeys(AppDatabase db, Migrator migrator) async {
  final plays = db.playEvents;
  final existing = await _columnNames(db, plays.actualTableName);
  if (!existing.contains(plays.playKey.name)) {
    await migrator.addColumn(plays, plays.playKey);
  }
  final index = db.playEventsPlayKey;
  if (!await _indexExists(db, index.entityName)) {
    await migrator.createIndex(index);
  }
}

/// Version 5. Existing rows (phone and imported) get version 0 and no loudness, so every song gets
/// a loudness fill-in pass.
Future<void> _addLoudness(AppDatabase db, Migrator migrator) async {
  final analysis = db.songAnalysis;
  final existing = await _columnNames(db, analysis.actualTableName);
  for (final column in [analysis.loudnessLufs, analysis.loudnessVersion]) {
    if (!existing.contains(column.name)) {
      await migrator.addColumn(analysis, column);
    }
  }
}

/// Version 7. Reads the old rows as text, because the code no longer knows their names. Nothing is
/// left to move when it runs again.
Future<void> _moveSoundTagsToMoods(AppDatabase db) async {
  // Both tables in one list would not change the result: one-mood fixes only touch the first four
  // moods, Sound fixes only Party and Acoustic.
  await _moveFixes(db, 'label_fixes', 'field', oldMoodFieldName, moodFixesOfOldMoodFix);
  await _moveFixes(db, 'tag_family_fixes', 'family', oldSoundKindName, moodFixesOfOldSoundFix);

  final pins = await db
      .customSelect('SELECT id, kind, label FROM pinned_labels ORDER BY position')
      .get();
  var position = 0;
  for (final pin in pins) {
    final id = pin.read<int>('id');
    var label = pin.read<String>('label');
    var kind = pin.read<String>('kind');
    if (kind == oldSoundKindName) {
      final mood = moodOfOldSoundTag(label);
      if (mood == null) {
        await db.customStatement('DELETE FROM pinned_labels WHERE id = ?', [id]);
        continue;
      }
      (kind, label) = (LabelKind.mood.name, mood.name);
    }
    // Every position is written: a removed Electronic pin would leave a gap.
    await db.customStatement(
      'UPDATE pinned_labels SET kind = ?, label = ?, position = ? WHERE id = ?',
      [kind, label, position++, id],
    );
  }
}

Future<void> _moveFixes(
  AppDatabase db,
  String table,
  String kindColumn,
  String oldKind,
  List<MoodFixStep> Function(LabelFixAction action, String? value) moodFixesOf,
) async {
  final old = await db
      .customSelect(
        'SELECT song_id, "action", value, created_at FROM $table WHERE $kindColumn = ? ORDER BY id',
        variables: [Variable.withString(oldKind)],
      )
      .get();
  for (final fix in old) {
    final action = LabelFixAction.values.byName(fix.read<String>('action'));
    for (final step in moodFixesOf(action, fix.readNullable<String>('value'))) {
      await db.customStatement(
        'INSERT INTO tag_family_fixes (song_id, family, "action", value, created_at) '
        'VALUES (?, ?, ?, ?, ?)',
        [
          fix.readNullable<int>('song_id'),
          TagFamily.mood.name,
          step.action.name,
          step.value,
          fix.read<int>('created_at'),
        ],
      );
    }
  }
  await db.customStatement('DELETE FROM $table WHERE $kindColumn = ?', [oldKind]);
}

/// Version 8. Existing playlists keep null: no sort picked yet.
Future<void> _addPlaylistSorts(AppDatabase db, Migrator migrator) async {
  Future<void> addTo(TableInfo table, List<GeneratedColumn> columns) async {
    // From before version 6, smart_playlists was just made with these columns.
    final existing = await _columnNames(db, table.actualTableName);
    for (final column in columns) {
      if (!existing.contains(column.name)) await migrator.addColumn(table, column);
    }
  }

  await addTo(db.playlists, [db.playlists.sortKey, db.playlists.isSortDescending]);
  await addTo(db.smartPlaylists, [db.smartPlaylists.sortKey, db.smartPlaylists.isSortDescending]);
}

/// Version 13. Existing rows keep null: a scan compares with the length shown, as before, and notes
/// Android's when the file is unchanged and the two differ.
Future<void> _addGuessedLength(AppDatabase db, Migrator migrator) async {
  final songs = db.songs;
  final existing = await _columnNames(db, songs.actualTableName);
  if (!existing.contains(songs.guessedDurationMs.name)) {
    await migrator.addColumn(songs, songs.guessedDurationMs);
  }
}

Future<bool> _indexExists(AppDatabase db, String indexName) async {
  final rows = await db
      .customSelect(
        "SELECT 1 FROM sqlite_master WHERE type = 'index' AND name = ?",
        variables: [Variable.withString(indexName)],
      )
      .get();
  return rows.isNotEmpty;
}

Future<Set<String>> _columnNames(AppDatabase db, String table) async {
  final rows = await db.customSelect('PRAGMA table_info("$table")').get();
  return {for (final row in rows) row.read<String>('name')};
}
