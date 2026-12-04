import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/migrations/migrations.dart';

import 'generated/schema.dart';

/// Migration harness. For each new schema version: dump the schema, regenerate
/// the helpers (commands in README.md here), and add a test that migrates
/// every older version to the new one with seeded rows.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('every dumped version is listed, up to the current one', () {
    expect(GeneratedHelper.versions.last, currentSchemaVersion,
        reason: 'Dump the schema after bumping the version (README.md).');
  });

  test('a fresh install (onCreate) has the schema the code expects', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.validateDatabaseSchema();
    await db.close();
  });

  for (final from in GeneratedHelper.versions) {
    test('migrates from v$from to v$currentSchemaVersion', () async {
      final connection = await verifier.startAt(from);
      final db = AppDatabase(connection);
      await verifier.migrateAndValidate(db, currentSchemaVersion);
      await db.close();
    });
  }
}
