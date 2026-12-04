# Database migrations

`schemas/drift_schema_vN.json` is the schema of each released version; `generated/` holds drift's helpers built from them. `migration_test.dart` checks that a fresh install and every older version end with the current schema.

When you change a table:
1. Bump `currentSchemaVersion` in `lib/data/migrations/migrations.dart` and add an `if (from < N)` step there that also backfills existing rows and is safe when part of the change is already there.
2. Regenerate the database code: `dart run build_runner build --delete-conflicting-outputs`.
3. Dump the new schema and regenerate the helpers, from the project root:
   ```
   dart run drift_dev schema dump lib/data/database/app_database.dart test/data/migrations/schemas/drift_schema_vN.json
   dart run drift_dev schema generate test/data/migrations/schemas/ test/data/migrations/generated/
   ```
4. Add a test that seeds rows at the old version (`generated/schema_vM.dart` tables) and checks them after `migrateAndValidate`.
