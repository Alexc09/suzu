import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/smart_rules.dart';
import 'package:music_player/platform/models.dart' show ChordModel;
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
    expect(
      GeneratedHelper.versions.last,
      currentSchemaVersion,
      reason: 'Dump the schema after bumping the version (README.md).',
    );
  });

  test('a fresh install (onCreate) has the schema the code expects', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.validateDatabaseSchema();
    await db.close();
  });

  group('v1 to v2 (Sound and Instrument scores, tag_family_fixes)', () {
    Future<AppDatabase> migratedFromV1WithOneSong({
      void Function(InitializedSchema schema)? before,
    }) async {
      final schema = await verifier.schemaAt(1);
      final raw = schema.rawDatabase;
      raw.execute(
        "INSERT INTO songs (id, media_store_id, path, "
        "relative_path, file_name, title, artist, album, album_artist, "
        "album_id, duration_ms, size_bytes, mime_type, date_added_sec, "
        "date_modified_sec) VALUES (1, 11, '/m/a.mp3', 'Music/', 'a.mp3', "
        "'Song A', 'Artist A', 'Album A', 'Artist A', 5, 200000, 4000000, "
        "'audio/mpeg', 1700000000, 1700000000)",
      );
      raw.execute(
        "INSERT INTO song_analysis (song_id, source, style1, "
        "style1_score, has_vocals, voice_probability, danceability, "
        "mood_happy, mood_sad, mood_relaxed, mood_aggressive, embedding, "
        "analysed_at) VALUES (1, 'imported', 'Pop---K-pop', 0.6, 1, 0.9, "
        "0.5, 0.5, 0.2, 0.3, 0.1, x'00000000', 1700000000)",
      );
      raw.execute(
        "INSERT INTO label_fixes (song_id, field, action, value, "
        "created_at) VALUES (1, 'style', 'remove', 'Pop---K-pop', 1700000000)",
      );
      before?.call(schema);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, currentSchemaVersion);
      return db;
    }

    test('keeps old rows; their new scores are empty', () async {
      final db = await migratedFromV1WithOneSong();
      final row = await db.analysisQueries.analysisFor(1);
      expect(row!.style1, 'Pop---K-pop');
      expect(row.soundParty, isNull);
      expect(row.soundAcoustic, isNull);
      expect(row.soundElectronic, isNull);
      expect(row.instrumentScoresJson, isNull);
      expect(await db.labelQueries.allFixes(), hasLength(1));
      expect(await db.tagFamilyFixQueries.allFixes(), isEmpty);
      await db.close();
    });

    test('is safe when part of the change is already there', () async {
      final db = await migratedFromV1WithOneSong(
        before: (schema) {
          final raw = schema.rawDatabase;
          raw.execute('ALTER TABLE song_analysis ADD COLUMN "sound_party" REAL NULL');
          // drift's own CREATE statement, so the schema check can read it.
          raw.execute(
            'CREATE TABLE "tag_family_fixes" ("id" INTEGER NOT NULL '
            'PRIMARY KEY AUTOINCREMENT, "song_id" INTEGER NULL REFERENCES '
            'songs (id) ON DELETE CASCADE, "family" TEXT NOT NULL, "action" '
            'TEXT NOT NULL, "value" TEXT NULL, "created_at" INTEGER NOT NULL)',
          );
          raw.execute(
            'CREATE INDEX tag_family_fixes_song '
            'ON tag_family_fixes (song_id)',
          );
        },
      );
      expect((await db.analysisQueries.analysisFor(1))!.soundParty, isNull);
      await db.close();
    });
  });

  group('v2 to v3 (language and BPM/key detector versions)', () {
    Future<AppDatabase> migratedFromV2({void Function(InitializedSchema schema)? before}) async {
      final schema = await verifier.schemaAt(2);
      final raw = schema.rawDatabase;
      raw.execute(
        "INSERT INTO songs (id, media_store_id, path, "
        "relative_path, file_name, title, artist, album, album_artist, "
        "album_id, duration_ms, size_bytes, mime_type, date_added_sec, "
        "date_modified_sec) VALUES (1, 11, '/m/a.mp3', 'Music/', 'a.mp3', "
        "'Song A', 'Artist A', 'Album A', 'Artist A', 5, 200000, 4000000, "
        "'audio/mpeg', 1700000000, 1700000000)",
      );
      raw.execute(
        "INSERT INTO song_analysis (song_id, source, style1, "
        "style1_score, has_vocals, voice_probability, danceability, "
        "mood_happy, mood_sad, mood_relaxed, mood_aggressive, embedding, "
        "analysed_at) VALUES (1, 'phone', 'Pop---K-pop', 0.6, 1, 0.9, "
        "0.5, 0.5, 0.2, 0.3, 0.1, x'00000000', 1700000000)",
      );
      before?.call(schema);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, currentSchemaVersion);
      return db;
    }

    test('phone rows from before get version 0, so they are filled in', () async {
      final db = await migratedFromV2();
      final row = await db.analysisQueries.analysisFor(1);
      expect(row!.style1, 'Pop---K-pop');
      expect(row.languageVersion, 0);
      expect(row.tempoKeyVersion, 0);
      expect(await db.analysisQueries.presentPhoneSungMediaStoreIdsNeedingLanguage(1), [11]);
      await db.close();
    });

    test('is safe when part of the change is already there', () async {
      final db = await migratedFromV2(
        before: (schema) => schema.rawDatabase.execute(
          'ALTER TABLE song_analysis ADD COLUMN "language_version" INTEGER '
          'NOT NULL DEFAULT 0',
        ),
      );
      expect((await db.analysisQueries.analysisFor(1))!.tempoKeyVersion, 0);
      await db.close();
    });
  });

  group('v3 to v4 (play keys)', () {
    Future<AppDatabase> migratedFromV3({void Function(InitializedSchema schema)? before}) async {
      final schema = await verifier.schemaAt(3);
      final raw = schema.rawDatabase;
      raw.execute(
        "INSERT INTO songs (id, media_store_id, path, "
        "relative_path, file_name, title, artist, album, album_artist, "
        "album_id, duration_ms, size_bytes, mime_type, date_added_sec, "
        "date_modified_sec) VALUES (1, 11, '/m/a.mp3', 'Music/', 'a.mp3', "
        "'Song A', 'Artist A', 'Album A', 'Artist A', 5, 200000, 4000000, "
        "'audio/mpeg', 1700000000, 1700000000)",
      );
      for (final startedAtSec in [1700000100, 1700000400]) {
        raw.execute(
          'INSERT INTO play_events (song_id, started_at, played_ms, outcome) '
          "VALUES (1, $startedAtSec, 200000, 'completed')",
        );
      }
      before?.call(schema);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, currentSchemaVersion);
      return db;
    }

    test('keeps old plays with no key, and a key is saved only once', () async {
      final db = await migratedFromV3();
      final rows = await db.select(db.playEvents).get();
      expect(rows.map((row) => row.playKey), [null, null]);
      Future<void> insertKeyed() => db.playEventQueries.insertEvents([
        PlayEventsCompanion.insert(
          songId: 1,
          startedAt: DateTime(2026, 12),
          playedMs: 40000,
          outcome: PlayOutcome.skipped,
          playKey: const Value('k-1'),
        ),
      ]);
      await insertKeyed();
      await insertKeyed();
      expect(await db.select(db.playEvents).get(), hasLength(3));
      await db.close();
    });

    test('is safe when part of the change is already there', () async {
      final db = await migratedFromV3(
        before: (schema) =>
            schema.rawDatabase.execute('ALTER TABLE play_events ADD COLUMN "play_key" TEXT NULL'),
      );
      expect(await db.select(db.playEvents).get(), hasLength(2));
      await db.close();
    });
  });

  group('v4 to v5 (loudness)', () {
    Future<AppDatabase> migratedFromV4({void Function(InitializedSchema schema)? before}) async {
      final schema = await verifier.schemaAt(4);
      final raw = schema.rawDatabase;
      for (final id in [1, 2]) {
        raw.execute(
          "INSERT INTO songs (id, media_store_id, path, "
          "relative_path, file_name, title, artist, album, album_artist, "
          "album_id, duration_ms, size_bytes, mime_type, date_added_sec, "
          "date_modified_sec) VALUES ($id, ${10 + id}, '/m/$id.mp3', 'Music/', "
          "'$id.mp3', 'Song $id', 'Artist', 'Album', 'Artist', 5, 200000, "
          "4000000, 'audio/mpeg', 1700000000, 1700000000)",
        );
      }
      for (final (id, source) in [(1, 'phone'), (2, 'imported')]) {
        raw.execute(
          "INSERT INTO song_analysis (song_id, source, style1, "
          "style1_score, has_vocals, voice_probability, danceability, "
          "mood_happy, mood_sad, mood_relaxed, mood_aggressive, embedding, "
          "analysed_at, language_version, tempo_key_version) VALUES ($id, "
          "'$source', 'Pop---K-pop', 0.6, 1, 0.9, 0.5, 0.5, 0.2, 0.3, 0.1, "
          "x'00000000', 1700000000, 1, 1)",
        );
      }
      before?.call(schema);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, currentSchemaVersion);
      return db;
    }

    test('phone and imported rows get version 0 and no loudness, so both are measured', () async {
      final db = await migratedFromV4();
      for (final songId in [1, 2]) {
        final row = (await db.analysisQueries.analysisFor(songId))!;
        expect(row.style1, 'Pop---K-pop');
        expect(row.languageVersion, 1);
        expect(row.loudnessVersion, 0);
        expect(row.loudnessLufs, isNull);
      }
      expect(await db.analysisQueries.presentMediaStoreIdsNeedingLoudness(1), [11, 12]);
      await db.close();
    });

    test('is safe when part of the change is already there', () async {
      final db = await migratedFromV4(
        before: (schema) => schema.rawDatabase.execute(
          'ALTER TABLE song_analysis ADD COLUMN "loudness_lufs" REAL NULL',
        ),
      );
      expect((await db.analysisQueries.analysisFor(2))!.loudnessVersion, 0);
      await db.close();
    });
  });

  group('v5 to v6 (smart playlists)', () {
    Future<AppDatabase> migratedFromV5({void Function(InitializedSchema schema)? before}) async {
      final schema = await verifier.schemaAt(5);
      schema.rawDatabase.execute(
        "INSERT INTO playlists (name, created_at, updated_at) VALUES ('Road trip', 1700000000, "
        '1700000000)',
      );
      before?.call(schema);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, currentSchemaVersion);
      return db;
    }

    test('adds an empty smart_playlists table and keeps playlists', () async {
      final db = await migratedFromV5();
      expect(await db.smartPlaylistQueries.all(), isEmpty);
      expect(await db.playlistQueries.allPlaylists(), hasLength(1));
      await db.close();
    });

    test('is safe when the table is already there', () async {
      final db = await migratedFromV5(
        before: (schema) => schema.rawDatabase.execute(
          'CREATE TABLE "smart_playlists" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
          '"name" TEXT NOT NULL, "rules_json" TEXT NOT NULL, "created_at" INTEGER NOT NULL, '
          '"updated_at" INTEGER NOT NULL)',
        ),
      );
      expect(await db.smartPlaylistQueries.all(), isEmpty);
      await db.close();
    });
  });

  group('v6 to v7 (moods replace the Sound tags)', () {
    /// Songs 1 to 4, every kind of old fix, pins with Electronic in the middle, and a smart
    /// playlist with a Sound rule.
    Future<AppDatabase> migratedFromV6() async {
      final schema = await verifier.schemaAt(6);
      final raw = schema.rawDatabase;
      for (var id = 1; id <= 4; id++) {
        raw.execute(
          'INSERT INTO songs (id, media_store_id, path, relative_path, file_name, title, artist, '
          'album, album_artist, album_id, duration_ms, size_bytes, mime_type, date_added_sec, '
          "date_modified_sec) VALUES ($id, 1$id, '/m/$id.mp3', 'Music/', '$id.mp3', 'Song $id', "
          "'Artist A', 'Album A', 'Artist A', 5, 200000, 4000000, 'audio/mpeg', 1700000000, "
          '1700000000)',
        );
      }
      void labelFix(int songId, String field, String action, String? value) => raw.execute(
        'INSERT INTO label_fixes (song_id, field, action, value, created_at) VALUES (?, ?, ?, ?, ?)',
        [songId, field, action, value, 1700000000 + songId],
      );
      void familyFix(int? songId, String family, String action, String? value) => raw.execute(
        'INSERT INTO tag_family_fixes (song_id, family, action, value, created_at) '
        'VALUES (?, ?, ?, ?, 1700000000)',
        [songId, family, action, value],
      );
      labelFix(1, 'mood', 'set', 'sad');
      labelFix(2, 'mood', 'clear', null);
      labelFix(2, 'bpm', 'set', '120');
      familyFix(1, 'sound', 'remove', 'party');
      familyFix(3, 'sound', 'clear', null);
      familyFix(3, 'sound', 'set', 'acoustic');
      familyFix(3, 'sound', 'set', 'electronic');
      familyFix(4, 'instrument', 'clear', null);
      familyFix(null, 'sound', 'hide', 'party');
      for (final (position, (kind, label)) in [
        ('style', 'Pop---K-pop'),
        ('sound', 'electronic'),
        ('sound', 'acoustic'),
        ('instrument', 'piano'),
      ].indexed) {
        raw.execute('INSERT INTO pinned_labels (kind, label, position) VALUES (?, ?, ?)', [
          kind,
          label,
          position,
        ]);
      }
      raw.execute(
        'INSERT INTO smart_playlists (name, rules_json, created_at, updated_at) '
        "VALUES ('Dance', ?, 1700000000, 1700000000)",
        [
          '{"version":1,"rules":[{"field":"sound","op":"is","values":["party"]},'
              '{"field":"mood","op":"is","values":["happy"]}]}',
        ],
      );
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, currentSchemaVersion);
      return db;
    }

    test('fixes keep their meaning', () async {
      final db = await migratedFromV6();
      final fixes = await (db.select(
        db.tagFamilyFixes,
      )..orderBy([(f) => OrderingTerm.asc(f.id)])).get();
      List<(String, String, String?)> of(int? songId) => [
        for (final f in fixes)
          if (f.songId == songId) (f.family.name, f.action.name, f.value),
      ];
      // The one mood replaces the first four only; Party keeps its own fix.
      expect(of(1), [
        ('mood', 'clear', 'firstFour'),
        ('mood', 'set', 'sad'),
        ('mood', 'remove', 'party'),
      ]);
      expect(of(2), [('mood', 'clear', 'firstFour')]);
      // "Don't tag" a sound never touched the first four. Electronic is gone.
      expect(of(3), [('mood', 'clear', 'partyAndAcoustic'), ('mood', 'set', 'acoustic')]);
      expect(of(4), [('instrument', 'clear', null)]);
      expect(of(null), [('mood', 'hide', 'party')]);
      expect(
        fixes.firstWhere((f) => f.songId == 1).createdAt,
        DateTime.fromMillisecondsSinceEpoch(1700000001 * 1000),
      );
      final labelFix = (await db.select(db.labelFixes).get()).single;
      expect((labelFix.songId, labelFix.field, labelFix.value), (2, LabelField.bpm, '120'));
      await db.close();
    });

    test('pins keep their order without Electronic, and no gap', () async {
      final db = await migratedFromV6();
      final pins = await (db.select(
        db.pinnedLabels,
      )..orderBy([(p) => OrderingTerm.asc(p.position)])).get();
      expect(
        [for (final p in pins) (p.position, p.kind, p.label)],
        [
          (0, LabelKind.style, 'Pop---K-pop'),
          (1, LabelKind.mood, 'acoustic'),
          (2, LabelKind.instrument, 'piano'),
        ],
      );
      await db.close();
    });

    test('a smart playlist with a Sound and a Mood rule asks for both moods', () async {
      final db = await migratedFromV6();
      final playlist = (await db.smartPlaylistQueries.all()).single;
      final rule = smartRulesFromJsonText(playlist.rulesJson).single;
      expect((rule.field, rule.matchesAll), (SmartField.mood, true));
      expect(rule.values, ['happy', 'party']);
      await db.close();
    });
  });

  group('v7 to v8 (the sort of each playlist)', () {
    Future<AppDatabase> migratedFromV7({bool hasPartOfTheChange = false}) async {
      final schema = await verifier.schemaAt(7);
      final raw = schema.rawDatabase;
      raw.execute(
        'INSERT INTO playlists (id, name, created_at, updated_at) '
        "VALUES (3, 'Evening', 1700000000, 1700000001)",
      );
      raw.execute(
        'INSERT INTO smart_playlists (id, name, rules_json, created_at, updated_at) '
        "VALUES (4, 'Liked', ?, 1700000000, 1700000001)",
        ['{"version":1,"rules":[{"field":"liked","op":"is","values":["yes"]}]}'],
      );
      if (hasPartOfTheChange) raw.execute('ALTER TABLE playlists ADD COLUMN sort_key TEXT NULL');
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, currentSchemaVersion);
      return db;
    }

    for (final hasPartOfTheChange in [false, true]) {
      test('keeps the playlists, with no sort picked (part of the change there: '
          '$hasPartOfTheChange)', () async {
        final db = await migratedFromV7(hasPartOfTheChange: hasPartOfTheChange);
        final playlist = (await db.select(db.playlists).get()).single;
        expect((playlist.id, playlist.name), (3, 'Evening'));
        expect((playlist.sortKey, playlist.isSortDescending), (null, null));
        expect(playlist.updatedAt, DateTime.fromMillisecondsSinceEpoch(1700000001 * 1000));
        final smart = (await db.smartPlaylistQueries.all()).single;
        expect((smart.id, smart.name), (4, 'Liked'));
        expect((smart.sortKey, smart.isSortDescending), (null, null));
        expect(smartRulesFromJsonText(smart.rulesJson).single.field, SmartField.liked);
        await db.close();
      });
    }
  });

  test('v8 to v9: songs stay, chords can be saved for each model', () async {
    final schema = await verifier.schemaAt(8);
    schema.rawDatabase.execute(
      'INSERT INTO songs (id, media_store_id, path, relative_path, file_name, title, artist, '
      'album, album_artist, album_id, duration_ms, size_bytes, mime_type, date_added_sec, '
      "date_modified_sec) VALUES (5, 50, '/a.mp3', 'Music/', 'a.mp3', 'Song', 'Artist', 'Album', "
      "'Artist', 1, 60000, 1, 'audio/mpeg', 1, 1)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, currentSchemaVersion);
    expect((await db.select(db.songs).get()).single.title, 'Song');
    expect(await db.select(db.songChordResults).get(), isEmpty);
    for (final model in ChordModel.values) {
      await db.chordQueries.save(
        SongChordResultsCompanion.insert(
          songId: 5,
          model: model,
          modelVersion: 1,
          songDurationMs: 60000,
          chordsJson: '{}',
          analysedAt: DateTime(2026),
        ),
      );
    }
    expect(await db.select(db.songChordResults).get(), hasLength(ChordModel.values.length));
    await db.close();
  });

  test('v9 to v10: saved chords stay, a song can have its own pick', () async {
    final schema = await verifier.schemaAt(9);
    schema.rawDatabase
      ..execute(
        'INSERT INTO songs (id, media_store_id, path, relative_path, file_name, title, artist, '
        'album, album_artist, album_id, duration_ms, size_bytes, mime_type, date_added_sec, '
        "date_modified_sec) VALUES (5, 50, '/a.mp3', 'Music/', 'a.mp3', 'Song', 'Artist', 'Album', "
        "'Artist', 1, 60000, 1, 'audio/mpeg', 1, 1)",
      )
      ..execute(
        'INSERT INTO song_chord_results (song_id, model, model_version, song_duration_ms, '
        "chords_json, analysed_at) VALUES (5, 'fast', 1, 60000, '{}', 1700000000)",
      );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, currentSchemaVersion);
    expect((await db.select(db.songChordResults).get()).single.chordsJson, '{}');
    expect(await db.chordQueries.pickOf(5), isNull);
    await db.chordQueries.savePick(5, ChordModel.fast);
    await db.chordQueries.savePick(5, ChordModel.detailed);
    expect(await db.chordQueries.pickOf(5), ChordModel.detailed);
    await db.customStatement('DELETE FROM songs');
    expect(await db.chordQueries.pickOf(5), isNull);
    await db.close();
  });

  test('v10 to v11: saved chords stay; their progressions go with them', () async {
    final schema = await verifier.schemaAt(10);
    schema.rawDatabase
      ..execute(
        'INSERT INTO songs (id, media_store_id, path, relative_path, file_name, title, artist, '
        'album, album_artist, album_id, duration_ms, size_bytes, mime_type, date_added_sec, '
        "date_modified_sec) VALUES (5, 50, '/a.mp3', 'Music/', 'a.mp3', 'Song', 'Artist', 'Album', "
        "'Artist', 1, 60000, 1, 'audio/mpeg', 1, 1)",
      )
      ..execute(
        'INSERT INTO song_chord_results (song_id, model, model_version, song_duration_ms, '
        "chords_json, analysed_at) VALUES (5, 'fast', 1, 60000, '{}', 1700000000)",
      );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, currentSchemaVersion);
    expect((await db.select(db.songChordResults).get()).single.chordsJson, '{}');
    expect(await db.select(db.songProgressionResults).get(), isEmpty);
    await db
        .into(db.songProgressionResults)
        .insert(
          SongProgressionResultsCompanion.insert(songId: 5, model: ChordModel.fast, rulesKey: 'a'),
        );
    await db.customStatement('DELETE FROM songs');
    expect(await db.select(db.songProgressionResults).get(), isEmpty);
    await db.close();
  });

  test('v11 to v12: made-up tempos and keys go, all others and the fixes stay', () async {
    final schema = await verifier.schemaAt(11);
    final raw = schema.rawDatabase;
    // (source, bpm, key, key strength, loudness) before, (bpm, key) after.
    const cases = [
      (('phone', 738.277, 'A minor', 0.0, null), (null, null)), // silence
      (('phone', 113.606, 'A minor', 0.0, null), (null, null)), // the faint noise of an empty file
      (('phone', 738.277, 'G major', 0.8441, -40.3), (null, 'G major')), // one click
      (('phone', 0.0, 'C major', 0.8, -20.0), (null, 'C major')), // too short for two beats
      (('phone', 110.11, 'A minor', 0.0, -31.7), (110.11, null)), // a hi-hat alone
      (('phone', 178.2056, 'C major', 0.8679, -21.8), (178.2056, 'C major')),
      (('phone', 120.0, 'E minor', 0.5984, null), (120.0, 'E minor')), // loudness not measured yet
      (('imported', 738.277, 'A minor', 0.0, null), (738.277, 'A minor')),
    ];
    for (final (i, (row, _)) in cases.indexed) {
      raw
        ..execute(
          'INSERT INTO songs (id, media_store_id, path, relative_path, file_name, title, artist, '
          'album, album_artist, album_id, duration_ms, size_bytes, mime_type, date_added_sec, '
          "date_modified_sec) VALUES (?, ?, ?, 'Music/', 'a.mp3', 'Song', 'Artist', 'Album', "
          "'Artist', 1, 60000, 1, 'audio/mpeg', 1, 1)",
          [i + 1, i + 1, '/$i.mp3'],
        )
        ..execute(
          'INSERT INTO song_analysis (song_id, source, bpm, bpm_confidence, musical_key, '
          'key_strength, loudness_lufs, tempo_key_version, has_vocals, voice_probability, '
          'danceability, mood_happy, mood_sad, mood_relaxed, mood_aggressive, embedding, '
          "analysed_at) VALUES (?, ?, ?, 5, ?, ?, ?, 1, 0, 0, 0, 0, 0, 0, 0, x'00', 1700000000)",
          [i + 1, row.$1, row.$2, row.$3, row.$4, row.$5],
        );
    }
    raw.execute(
      "INSERT INTO label_fixes (song_id, field, action, value, created_at) VALUES (1, 'bpm', "
      "'set', '90', 1700000000)",
    );
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, currentSchemaVersion);
    for (final (i, (_, after)) in cases.indexed) {
      final row = (await db.analysisQueries.analysisFor(i + 1))!;
      expect((row.bpm, row.musicalKey), after, reason: 'case $i');
      expect(row.bpmConfidence, after.$1 == null ? isNull : 5);
      expect(row.tempoKeyVersion, 1);
    }
    expect((await db.select(db.labelFixes).get()).single.value, '90');
    // Only the songs left with neither are asked for again, not the library.
    expect(await db.analysisQueries.presentPhoneMediaStoreIdsNeedingTempoKey(1), [1, 2]);
    await db.close();
  });

  for (final hasPartOfTheChange in [false, true]) {
    test(
      'v12 to v13: songs stay, with no guessed length (column there: $hasPartOfTheChange)',
      () async {
        final schema = await verifier.schemaAt(12);
        schema.rawDatabase.execute(
          'INSERT INTO songs (id, media_store_id, path, relative_path, file_name, title, artist, '
          'album, album_artist, album_id, duration_ms, size_bytes, mime_type, date_added_sec, '
          "date_modified_sec) VALUES (5, 50, '/a.mp3', 'Music/', 'a.mp3', 'Song', 'Artist', 'Album', "
          "'Artist', 1, 60000, 1, 'audio/mpeg', 1, 1)",
        );
        if (hasPartOfTheChange) {
          schema.rawDatabase.execute(
            'ALTER TABLE songs ADD COLUMN guessed_duration_ms INTEGER NULL',
          );
        }
        final db = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(db, currentSchemaVersion);
        final song = (await db.select(db.songs).get()).single;
        expect((song.title, song.durationMs, song.guessedDurationMs), ('Song', 60000, null));
        await db.close();
      },
    );
  }

  for (final hasPartOfTheChange in [false, true]) {
    test('v13 to v14: room for own chord progressions, the rest stays (table there: '
        '$hasPartOfTheChange)', () async {
      final schema = await verifier.schemaAt(13);
      schema.rawDatabase.execute(
        'INSERT INTO smart_playlists (id, name, rules_json, created_at, updated_at) '
        "VALUES (3, 'Quiet focus', '[]', 1, 1)",
      );
      if (hasPartOfTheChange) {
        schema.rawDatabase.execute(
          'CREATE TABLE own_progressions (id TEXT NOT NULL, name TEXT NOT NULL, '
          'steps_json TEXT NOT NULL, created_at INTEGER NOT NULL, PRIMARY KEY (id))',
        );
      }
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, currentSchemaVersion);
      expect((await db.select(db.smartPlaylists).get()).single.name, 'Quiet focus');
      expect(await db.select(db.ownProgressions).get(), isEmpty);
      await db.close();
    });
  }

  for (final hasPartOfTheChange in [false, true]) {
    test('v14 to v15: room for lyric shifts, the songs stay (table there: '
        '$hasPartOfTheChange)', () async {
      final schema = await verifier.schemaAt(14);
      schema.rawDatabase.execute(
        'INSERT INTO songs (id, media_store_id, path, relative_path, file_name, title, artist, '
        'album, album_artist, album_id, duration_ms, size_bytes, mime_type, date_added_sec, '
        "date_modified_sec) VALUES (5, 50, '/a.mp3', 'Music/', 'a.mp3', 'Song', 'Artist', 'Album', "
        "'Artist', 1, 60000, 1, 'audio/mpeg', 1, 1)",
      );
      if (hasPartOfTheChange) {
        schema.rawDatabase.execute(
          'CREATE TABLE song_lyric_shifts (song_id INTEGER NOT NULL REFERENCES songs (id) '
          'ON DELETE CASCADE, times_key TEXT NOT NULL, shift_ms INTEGER NOT NULL, '
          'PRIMARY KEY (song_id, times_key))',
        );
      }
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, currentSchemaVersion);
      expect((await db.select(db.songs).get()).single.title, 'Song');
      expect(await db.select(db.songLyricShifts).get(), isEmpty);
      await db.close();
    });
  }

  for (final hasPartOfTheChange in [false, true]) {
    test('v15 to v16: room for notes on songs, songs and ratings stay (table there: '
        '$hasPartOfTheChange)', () async {
      final schema = await verifier.schemaAt(15);
      schema.rawDatabase.execute(
        'INSERT INTO songs (id, media_store_id, path, relative_path, file_name, title, artist, '
        'album, album_artist, album_id, duration_ms, size_bytes, mime_type, date_added_sec, '
        "date_modified_sec) VALUES (5, 50, '/a.mp3', 'Music/', 'a.mp3', 'Song', 'Artist', 'Album', "
        "'Artist', 1, 60000, 1, 'audio/mpeg', 1, 1)",
      );
      schema.rawDatabase.execute('INSERT INTO ratings (song_id, stars, rated_at) VALUES (5, 4, 1)');
      if (hasPartOfTheChange) {
        schema.rawDatabase.execute(
          'CREATE TABLE song_notes (song_id INTEGER NOT NULL REFERENCES songs (id) '
          'ON DELETE CASCADE, words TEXT NOT NULL, written_at INTEGER NOT NULL, '
          'PRIMARY KEY (song_id))',
        );
      }
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, currentSchemaVersion);
      expect((await db.select(db.songs).get()).single.title, 'Song');
      expect((await db.select(db.ratings).get()).single.stars, 4);
      expect(await db.select(db.songNotes).get(), isEmpty);
      await db.close();
    });
  }

  for (final from in GeneratedHelper.versions) {
    test('migrates from v$from to v$currentSchemaVersion', () async {
      final connection = await verifier.startAt(from);
      final db = AppDatabase(connection);
      await verifier.migrateAndValidate(db, currentSchemaVersion);
      await db.close();
    });
  }
}
