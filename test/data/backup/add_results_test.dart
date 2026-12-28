import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_file_exception.dart';
import 'package:music_player/data/backup/backup_service.dart';
import 'package:music_player/data/backup/backup_zip.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/queries/song_note_queries.dart';
import 'package:music_player/platform/models.dart' show ChordModel;

import '../test_kit.dart';
import 'backup_test_kit.dart';
import 'chords_backup_test.dart' show chordsRow;

final _at = DateTime(2026, 11, 3, 8);

/// The only tables a file with results may add rows to.
const _resultTables = {'song_analysis', 'song_chord_results'};

/// Adding the results of Suzu's computer program (`BackupService.addResults`), through the real file.
void main() {
  late BackupPhone phone;
  late AppDatabase computer;

  setUp(() {
    phone = BackupPhone(settings: {'themeMode': 'dark', 'chords.model': 'detailed'});
    computer = inMemoryDatabase();
  });
  tearDown(() async {
    await phone.close();
    await computer.close();
  });

  /// Songs on the computer, in another folder than on the phone, and which results they have.
  Future<void> seedComputer({
    required List<int> songs,
    List<int> analysed = const [],
    List<int> fast = const [],
    List<int> detailed = const [],
  }) async {
    final ids = await seedSongs(computer, [
      for (final song in songs)
        scannedSong(song, storage: '/Volumes/Songs/', relativePath: 'Copies/'),
    ]);
    int idOf(int song) => ids[songs.indexOf(song)];
    for (final song in analysed) {
      await computer.into(computer.songAnalysis).insert(fullResult(idOf(song)));
    }
    for (final (model, withChords) in [(ChordModel.fast, fast), (ChordModel.detailed, detailed)]) {
      for (final song in withChords) {
        await computer.into(computer.songChordResults).insert(chordsRow(idOf(song), model));
      }
    }
  }

  Future<AddedResults> addFromComputer({BackupService? service}) async {
    final adding = service ?? phone.service;
    final document = await adding.read(await resultsFileOf(computer));
    expect(document.holdsOnlyResults, isTrue);
    return adding.addResults(document);
  }

  /// Something of the user's in every table, on [first] and [second].
  Future<void> seedUser(int first, int second) async {
    final db = phone.db;
    await db.favouriteQueries.addFavourite(first, _at);
    await db.favouriteQueries.setRating(second, 4, _at);
    await db.saveSongNote(first, 'By the sea.', _at);
    await seedPlaylist(db, 'Mine', [second, first]);
    await seedPlay(db, first, _at);
    await db
        .into(db.labelFixes)
        .insert(
          LabelFixesCompanion.insert(
            songId: Value(first),
            field: LabelField.values.first,
            action: LabelFixAction.set,
            value: const Value('x'),
            createdAt: _at,
          ),
        );
    await db
        .into(db.tagFamilyFixes)
        .insert(
          TagFamilyFixesCompanion.insert(
            songId: Value(second),
            family: TagFamily.values.first,
            action: LabelFixAction.set,
            value: const Value('party'),
            createdAt: _at,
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
      SmartPlaylistsCompanion.insert(name: 'Gym', rulesJson: '[]', createdAt: _at, updatedAt: _at),
    );
    await db
        .into(db.songChordPicks)
        .insert(SongChordPicksCompanion.insert(songId: Value(first), model: ChordModel.fast));
    await db
        .into(db.ownProgressions)
        .insert(
          OwnProgressionsCompanion.insert(
            id: 'own-1',
            name: 'Rainy day',
            stepsJson: '["1*","4*","5*"]',
            createdAt: _at,
          ),
        );
    await db
        .into(db.songLyricShifts)
        .insert(SongLyricShiftsCompanion.insert(songId: first, timesKey: 'abc', shiftMs: 900));
    await db
        .into(db.songProgressionResults)
        .insert(
          SongProgressionResultsCompanion.insert(
            songId: second,
            model: ChordModel.fast,
            rulesKey: 'rules',
          ),
        );
  }

  for (final isInIsolate in [false, true]) {
    test('only empty places are filled, and nothing of the user’s changes'
        '${isInIsolate ? ' (with the real background work)' : ''}', () async {
      // Song 1 has nothing yet, 2 has all of its own, 3 only Fast chords, 4's file is gone.
      final [first, second, third, gone] = await seedSongs(phone.db, [
        for (var song = 1; song <= 4; song++) scannedSong(song),
      ]);
      await phone.db.songQueries.setSongsMissing([gone], isMissing: true);
      await phone.db.into(phone.db.songAnalysis).insert(bareResult(second));
      for (final (id, model) in [
        (second, ChordModel.fast),
        (second, ChordModel.detailed),
        (third, ChordModel.fast),
      ]) {
        await phone.db.into(phone.db.songChordResults).insert(chordsRow(id, model, root: 3));
      }
      await seedUser(first, second);
      await phone.pickFolder();
      // Song 5 is only on the computer.
      await seedComputer(
        songs: [1, 2, 3, 4, 5],
        analysed: [1, 2, 4, 5],
        fast: [1, 2, 3, 4, 5],
        detailed: [1, 2, 3],
      );
      final before = await allTablesOf(phone.db);
      for (final MapEntry(key: table, value: rows) in before.entries) {
        if (table == 'music_folders') continue; // Which folders to scan: nothing to do with songs.
        expect(rows, isNotEmpty, reason: '$table is compared with something in it');
      }
      final settings = await phone.keyValues.readAll();
      final sound = phone.sound.exportedSettings;

      final added = await addFromComputer(
        service: isInIsolate ? phone.serviceWith(<R>(work) => Isolate.run(work)) : null,
      );

      expect(added.analysisMediaStoreIds, [1]);
      expect(added.chordSongs, 2, reason: 'song 1, and song 3 its Detailed chords');
      final after = await allTablesOf(phone.db);
      for (final MapEntry(key: table, value: rows) in before.entries) {
        if (_resultTables.contains(table)) {
          for (final row in rows) {
            expect(after[table], contains(equals(row)), reason: '$table keeps its own');
          }
        } else {
          expect(after[table], rows, reason: table);
        }
      }
      expect(after['song_analysis'], hasLength(before['song_analysis']!.length + 1));
      expect(after['song_chord_results'], hasLength(before['song_chord_results']!.length + 3));
      expect(await phone.keyValues.readAll(), settings);
      expect(phone.sound.exportedSettings, sound);
      expect(phone.sound.imported, isEmpty);
      expect(phone.sound.measuredLoudness.keys, [1]);
      expect(phone.folderFiles.filesByFolder[phone.folderUri] ?? const {}, isEmpty);

      // The same file again.
      final again = await addFromComputer();
      expect(again.analysisMediaStoreIds, isEmpty);
      expect(again.chordSongs, 0);
      expect(await allTablesOf(phone.db), after);
    });
  }

  test('only chords', () async {
    await seedSongs(phone.db, [scannedSong(1), scannedSong(2)]);
    await seedComputer(songs: [1, 2, 3], fast: [1, 2, 3]);
    final added = await addFromComputer();
    expect(added.analysisMediaStoreIds, isEmpty);
    expect(added.chordSongs, 2);
    expect(await phone.db.select(phone.db.songAnalysis).get(), isEmpty);
  });

  test('songs that are not on the phone at all', () async {
    await seedSongs(phone.db, [scannedSong(8), scannedSong(9)]);
    await seedComputer(songs: [1, 2], analysed: [1, 2], detailed: [1, 2]);
    final before = await allTablesOf(phone.db);
    final added = await addFromComputer();
    expect(added.analysisMediaStoreIds, isEmpty);
    expect(added.chordSongs, 0);
    expect(await allTablesOf(phone.db), before);
  });

  test('an earlier restore can still be undone, and its copy in the folder stays', () async {
    final [first, second] = await seedSongs(phone.db, [scannedSong(1), scannedSong(2)]);
    await phone.db.into(phone.db.songChordResults).insert(chordsRow(second, ChordModel.fast));
    await seedUser(first, second);
    await phone.pickFolder();
    final other = BackupPhone(settings: {'themeMode': 'light'});
    addTearDown(other.close);
    final [theirs] = await seedSongs(other.db, [scannedSong(1)]);
    await other.db.favouriteQueries.setRating(theirs, 1, _at);
    await seedPlaylist(other.db, 'Theirs', [theirs]);
    await other.pickFolder();
    final saved = (await other.service.backUpNow()).written;

    final mine = await allTablesOf(phone.db);
    final backup = await phone.service.read(other.savedBytes(saved.fileName));
    final outcome = await phone.service.restore(backup);
    List<String> files() => [...phone.folderFiles.filesByFolder[phone.folderUri]!.keys];
    final copies = files();
    expect(copies.single, contains('before-restore'));
    final lastSaved = await phone.backupSettings.readLastSaved();

    await seedComputer(songs: [1, 2], analysed: [1, 2]);
    expect((await addFromComputer()).analysisMediaStoreIds, [1, 2]);
    expect(files(), copies);
    expect(await phone.backupSettings.readLastSaved(), lastSaved);

    await phone.service.undo(outcome);
    final after = await allTablesOf(phone.db);
    for (final MapEntry(key: table, value: rows) in mine.entries) {
      if (table != 'song_analysis') expect(after[table], rows, reason: table);
    }
    expect(after['song_analysis'], hasLength(2), reason: 'the results stay');
    expect((await phone.keyValues.readAll())['themeMode'], 'dark');
  });

  test('when the chords can not be saved, no song gets anything', () async {
    await seedSongs(phone.db, [scannedSong(1)]);
    await seedComputer(songs: [1], analysed: [1], fast: [1]);
    await phone.db.customStatement(
      'CREATE TRIGGER full BEFORE INSERT ON song_chord_results '
      "BEGIN SELECT RAISE(ABORT, 'database or disk is full'); END",
    );
    final before = await allTablesOf(phone.db);
    await expectLater(addFromComputer(), throwsException);
    expect(await allTablesOf(phone.db), before);
  });

  test('a damaged file and one from a newer version are refused as backups are', () async {
    await seedComputer(songs: [1], analysed: [1], fast: [1]);
    final file = await resultsFileOf(computer);
    for (final (bytes, problem) in [
      (Uint8List.sublistView(file, 0, file.length ~/ 2), BackupFileProblem.damaged),
      (_ofNewerVersion(file), BackupFileProblem.newerVersion),
    ]) {
      await expectLater(
        phone.service.read(bytes),
        throwsA(isA<BackupFileException>().having((e) => e.problem, 'problem', problem)),
      );
    }
  });
}

Uint8List _ofNewerVersion(Uint8List file) {
  final changed = Archive();
  for (final entry in ZipDecoder().decodeBytes(file)) {
    var content = entry.content;
    if (entry.name == backupEntryName) {
      final json = jsonDecode(utf8.decode(content)) as Map<String, Object?>;
      content = utf8.encode(jsonEncode({...json, 'version': 2}));
    }
    changed.add(ArchiveFile.bytes(entry.name, content));
  }
  return ZipEncoder().encodeBytes(changed);
}
