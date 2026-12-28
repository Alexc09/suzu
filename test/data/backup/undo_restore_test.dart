import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/backup/backup_service.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/queries/song_note_queries.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart' show ChordModel;

import '../test_kit.dart';
import 'backup_test_kit.dart';

/// Every row of every table, as SQLite has it.
Future<Map<String, List<Map<String, Object?>>>> _allTables(AppDatabase db) async => {
  for (final table in db.allTables)
    table.actualTableName: [
      for (final row
          in await db.customSelect('SELECT * FROM "${table.actualTableName}" ORDER BY rowid').get())
        row.data,
    ],
};

void main() {
  for (final (name, isInIsolate) in [('', false), (' (with the real background work)', true)]) {
    test('Undo restore gives back every table as it was$name', () async {
      final phone = BackupPhone();
      addTearDown(phone.close);
      final db = phone.db;
      final library = LibraryRepository(db, phone.clock.asClock);
      final at = DateTime(2026, 11, 3, 8);

      // a.mp3 is deleted and b.mp3 renamed to a.mp3: two rows with one path, each with its own stars.
      final first = scannedSong(1, fileName: 'a.mp3', title: 'First');
      await library.applyScan([
        first,
        scannedSong(2, fileName: 'b.mp3', title: 'Second', durationMs: 90000, sizeBytes: 7),
      ]);
      final ids = {for (final song in await db.songQueries.allSongs()) song.title: song.id};
      final (deleted, renamed) = (ids['First']!, ids['Second']!);
      await db.favouriteQueries.setRating(deleted, 4, at);
      await db.favouriteQueries.setRating(renamed, 2, at);
      await library.applyScan([
        scannedSong(2, fileName: 'a.mp3', title: 'Second', durationMs: 90000, sizeBytes: 7),
      ]);

      await db.favouriteQueries.addFavourite(deleted, at);
      await db.saveSongNote(deleted, 'By the sea.', at);
      await seedPlaylist(db, 'Gone', []);
      await db.delete(db.playlists).go(); // So ids don't start at 1.
      await seedPlaylist(db, 'Mine', [renamed, deleted, renamed]);
      await seedPlay(db, deleted, at);
      await db
          .into(db.labelFixes)
          .insert(
            LabelFixesCompanion.insert(
              songId: Value(deleted),
              field: LabelField.values.first,
              action: LabelFixAction.set,
              value: const Value('x'),
              createdAt: at,
            ),
          );
      await db
          .into(db.tagFamilyFixes)
          .insert(
            TagFamilyFixesCompanion.insert(
              songId: Value(renamed),
              family: TagFamily.values.first,
              action: LabelFixAction.set,
              value: const Value('party'),
              createdAt: at,
            ),
          );
      await db
          .into(db.pinnedLabels)
          .insert(
            PinnedLabelsCompanion.insert(
              kind: LabelKind.values.first,
              label: 'Pop---K-pop',
              position: 0,
            ),
          );
      await db.smartPlaylistQueries.insertRow(
        SmartPlaylistsCompanion.insert(
          name: 'Gym',
          rulesJson: '[]',
          createdAt: at,
          updatedAt: at,
          sortKey: const Value('title'),
        ),
      );
      await db
          .into(db.songChordPicks)
          .insert(
            SongChordPicksCompanion.insert(songId: Value(deleted), model: ChordModel.values.first),
          );

      // The backup of another phone: other stars, playlist and plays for the same path.
      final other = BackupPhone();
      addTearDown(other.close);
      final otherId = (await seedSongs(other.db, [first])).single;
      await other.db.favouriteQueries.setRating(otherId, 5, at);
      await other.db.saveSongNote(otherId, 'In the hills.', at);
      await seedPlaylist(other.db, 'Theirs', [otherId]);
      await seedPlay(other.db, otherId, at.add(const Duration(days: 1)));
      final document = await other.service.snapshot();

      final service = isInIsolate
          ? phone.serviceWith(<R>(work) => Isolate.run(work))
          : phone.service;
      final before = await _allTables(db);
      final outcome = await service.restore(document);
      expect(await _allTables(db), isNot(before));
      await service.undo(outcome);
      final after = await _allTables(db);
      for (final MapEntry(key: table, value: rows) in before.entries) {
        expect(after[table], rows, reason: table);
      }
    });
  }

  group('a restore that fails late leaves everything as it was:', () {
    /// A phone with "Mine", and a backup from another one with "Theirs", other settings and sound.
    Future<(BackupPhone, BackupDocument)> phoneAndBackup() async {
      final other = BackupPhone(settings: {'themeMode': 'dark'});
      addTearDown(other.close);
      final song = (await seedSongs(other.db, [scannedSong(1)])).single;
      await seedPlaylist(other.db, 'Theirs', [song]);
      other.sound.exportedSettings = _sound('theirs');
      final phone = BackupPhone(settings: {'themeMode': 'light'});
      addTearDown(phone.close);
      final id = (await seedSongs(phone.db, [scannedSong(1)])).single;
      await phone.db.favouriteQueries.setRating(id, 4, DateTime(2026, 11, 3));
      await seedPlaylist(phone.db, 'Mine', [id]);
      phone.sound.exportedSettings = _sound('mine');
      return (phone, await other.service.snapshot());
    }

    Future<void> expectAsItWas(BackupPhone phone, Map<String, Object?> before) async {
      expect(await _allTables(phone.db), before);
      expect(await phone.keyValues.readAll(), _light);
      expect(phone.sound.exportedSettings, _sound('mine'));
    }

    test('the tables can not be saved', () async {
      final (phone, backup) = await phoneAndBackup();
      final before = await _allTables(phone.db);
      await phone.db.customStatement(
        'CREATE TRIGGER full BEFORE INSERT ON playlists '
        "BEGIN SELECT RAISE(ABORT, 'database or disk is full'); END",
      );
      await expectLater(phone.service.restore(backup), throwsA(anything));
      await expectAsItWas(phone, before);
    });

    for (final isSound in [true, false]) {
      test('Undo, when the ${isSound ? 'sound' : 'tables'} can not be saved', () async {
        final (phone, backup) = await phoneAndBackup();
        final outcome = await phone.service.restore(backup);
        final restored = await _allTables(phone.db);
        final BackupService service;
        if (isSound) {
          service = phone.serviceWith(<R>(work) async => await work(), sound: _FullSound());
        } else {
          service = phone.service;
          // Refused at the very end, when the settings are saved already.
          await phone.db.customStatement('CREATE TABLE there (id INTEGER PRIMARY KEY)');
          await phone.db.customStatement(
            'CREATE TABLE late (id INTEGER REFERENCES there (id) DEFERRABLE INITIALLY DEFERRED)',
          );
          await phone.db.customStatement(
            'CREATE TRIGGER full AFTER INSERT ON playlists BEGIN INSERT INTO late VALUES (9); END',
          );
        }
        await expectLater(service.undo(outcome), throwsA(anything));
        expect(await _allTables(phone.db), restored);
        expect((await phone.keyValues.readAll())['themeMode'], 'dark');
        expect(phone.sound.exportedSettings, _sound('theirs'));
      });
    }

    test('the settings can not be saved', () async {
      final (phone, backup) = await phoneAndBackup();
      final before = await _allTables(phone.db);
      final store = _FullOnce({'themeMode': 'light'});
      final keyValues = KeyValueSettings(store);
      await expectLater(
        phone.serviceWith(<R>(work) async => await work(), settings: keyValues).restore(backup),
        throwsA(isA<FileSystemException>()),
      );
      expect(await keyValues.readAll(), _light);
      expect(await store.read(), _light);
      await expectAsItWas(phone, before);
    });
  });
}

/// Kotlin can't save its sound settings (the phone is full).
class _FullSound extends FakeSoundService {
  @override
  Future<void> importSettings(Map<String, Object?> settings) async =>
      throw PlatformException(code: 'IOException', message: 'No space left on device');
}

/// The settings before; put back, they also say that there are no own sounds.
final Matcher _light = anyOf({
  'themeMode': 'light',
}, equals({'themeMode': 'light', 'effects.ownSounds': <Object?>[]}));

Map<String, Object?> _sound(String preset) => {
  'version': 1,
  'outputs': [
    {'id': 'phone', 'preset': preset},
  ],
};

/// The phone is full at the first write.
class _FullOnce extends InMemorySettingsStore {
  _FullOnce(super.initial);

  bool _isFull = true;

  @override
  Future<void> write(Map<String, Object?> settings) async {
    if (_isFull) {
      _isFull = false;
      throw const FileSystemException('No space left on device');
    }
    await super.write(settings);
  }
}
