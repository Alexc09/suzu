import 'package:drift/drift.dart';

/// The current schema version. Bump it with every schema change, add a step
/// below, dump the new schema (see `test/data/migrations/README.md`) and add
/// a migration test.
const int currentSchemaVersion = 1;

/// Builds the migration strategy for [db].
///
/// Version 1 is the first schema, so there are no upgrade steps yet. Each
/// later version adds one `if (from < n)` step that is safe on a database
/// that already has part of the change.
MigrationStrategy buildMigrationStrategy(GeneratedDatabase db) {
  return MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: (migrator, from, to) async {
      if (from > to) {
        throw StateError('Cannot downgrade the database from $from to $to.');
      }
      // No upgrade steps yet: version 1 is the first schema.
    },
    beforeOpen: (details) async {
      await db.customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
