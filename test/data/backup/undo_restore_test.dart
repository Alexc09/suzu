import 'dart:isolate';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/library_repository.dart';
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
}
