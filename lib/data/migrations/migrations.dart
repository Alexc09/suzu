import 'package:drift/drift.dart';

import '../database/app_database.dart';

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
const int currentSchemaVersion = 6;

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
