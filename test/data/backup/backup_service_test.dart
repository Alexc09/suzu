import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_analysis.dart';
import 'package:music_player/data/backup/backup_chords.dart';
import 'package:music_player/data/backup/backup_content.dart';
import 'package:music_player/data/backup/backup_file_names.dart';
import 'package:music_player/data/backup/backup_codec.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/backup/backup_file_exception.dart';
import 'package:music_player/data/backup/backup_folder.dart';
import 'package:music_player/data/backup/backup_service.dart';
import 'package:music_player/data/backup/backup_song_matcher.dart';
import 'package:music_player/data/backup/backup_zip.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/settings/backup_settings_store.dart';
import 'package:music_player/data/settings/effects_store.dart';
import 'package:music_player/platform/backup_folder_service.dart';
import 'package:music_player/platform/models.dart' show ChordModel;

import '../test_kit.dart';
import 'backup_test_kit.dart';

/// Fills [phone] with one of everything a backup holds, on songs 1–4.
Future<List<int>> seedUserData(BackupPhone phone) async {
  final db = phone.db;
  final ids = await seedSongs(db, [
    for (final n in [1, 2, 3, 4]) scannedSong(n, title: 'Song $n', artist: 'Artist $n'),
  ]);
  await seedPlaylist(db, 'Road trip', [ids[0], ids[2], ids[0]]);
  await seedPlaylist(db, 'Empty one', []);
  await db
      .into(db.favourites)
      .insert(FavouritesCompanion.insert(songId: Value(ids[1]), addedAt: DateTime.utc(2026, 2, 1)));
  await db
      .into(db.ratings)
      .insert(
        RatingsCompanion.insert(songId: Value(ids[2]), stars: 4, ratedAt: DateTime.utc(2026, 2, 2)),
      );
  await db
      .into(db.playEvents)
      .insert(
        PlayEventsCompanion.insert(
          songId: ids[0],
          startedAt: DateTime.utc(2026, 3, 1, 8),
          playedMs: 180000,
          outcome: PlayOutcome.completed,
          playKey: const Value('play-1'),
        ),
      );
  await seedPlay(db, ids[3], DateTime.utc(2025, 12, 1), outcome: PlayOutcome.skipped);
  await db
      .into(db.labelFixes)
      .insert(
        LabelFixesCompanion.insert(
          songId: Value(ids[1]),
          field: LabelField.style,
          action: LabelFixAction.remove,
          value: const Value('Pop---K-pop'),
          createdAt: DateTime.utc(2026, 4, 1),
        ),
      );
  await db
      .into(db.labelFixes)
      .insert(
        LabelFixesCompanion.insert(
          field: LabelField.language,
          action: LabelFixAction.hide,
          value: const Value('ko'),
          createdAt: DateTime.utc(2026, 4, 2),
        ),
      );
  await db
      .into(db.tagFamilyFixes)
      .insert(
        TagFamilyFixesCompanion.insert(
          songId: Value(ids[3]),
          family: TagFamily.instrument,
          action: LabelFixAction.set,
          value: const Value('violin'),
          createdAt: DateTime.utc(2026, 4, 3),
        ),
      );
  for (final (position, label) in ['Rock', 'Jazz'].indexed) {
    await db
        .into(db.pinnedLabels)
        .insert(
          PinnedLabelsCompanion.insert(kind: LabelKind.style, label: label, position: position),
        );
  }
  await phone.keyValues.writeAll({
    'themeMode': 'dark',
    'lyrics.onlineLookup': true,
    'onboardingFinished': true,
  });
  return ids;
}

Future<Uint8List> onlyBackupBytes(BackupPhone phone) async {
  final files = phone.folderFiles.filesByFolder[phone.folderUri]!;
  return files.values.single.bytes;
}

void main() {
  late BackupPhone oldPhone;
  late BackupPhone newPhone;

  setUp(() {
    oldPhone = BackupPhone();
    newPhone = BackupPhone(settings: {'onboardingFinished': false, 'themeMode': 'light'});
  });
  tearDown(() async {
    await oldPhone.close();
    await newPhone.close();
  });

  group('back up and restore', () {
    test('a backup restored into an empty phone with the same songs gives the same data', () async {
      await seedUserData(oldPhone);
      await oldPhone.pickFolder();
      final saved = (await oldPhone.service.backUpNow()).written;
      expect(saved.fileName, 'backup-2026-12-06-0930.zip');

      await seedSongs(newPhone.db, [
        for (final n in [1, 2, 3, 4])
          scannedSong(n + 100, fileName: 'song $n.mp3', title: 'Song $n', artist: 'Artist $n'),
      ]);
      final document = await newPhone.service.read(await onlyBackupBytes(oldPhone));
      final outcome = await newPhone.service.restore(document);

      expect(await userDataOf(newPhone.db), await userDataOf(oldPhone.db));
      expect(outcome.skips.isEmpty, isTrue);
      expect(outcome.matchedBy[SongMatchKind.path], 4);
      expect(outcome.addedPlayCount, 2);
      // Settings come back; this phone's own keys stay.
      expect(newPhone.store.saved['themeMode'], 'dark');
      expect(newPhone.store.saved['lyrics.onlineLookup'], true);
      expect(newPhone.store.saved['onboardingFinished'], false);
    });

    test('a backup never holds the per-phone settings', () async {
      await seedUserData(oldPhone);
      await oldPhone.pickFolder();
      final document = await oldPhone.service.snapshot();
      expect(document.settings!.keys, containsAll(['themeMode', 'lyrics.onlineLookup']));
      expect(document.settings!.keys.where(isPerPhoneTestKey), isEmpty);
    });

    test('songs that moved are found by folder and name or by title, artist and length', () async {
      await seedUserData(oldPhone);
      final document = await oldPhone.service.snapshot();
      await seedSongs(newPhone.db, [
        // Same folder and name on an SD card: another full path.
        scannedSong(201, fileName: 'song 1.mp3', title: 'Song 1', artist: 'Artist 1'),
        // Moved and renamed, 1.5 s shorter after re-encoding: found by title, artist and length.
        scannedSong(
          202,
          relativePath: 'Music/Moved/',
          fileName: 'renamed.mp3',
          title: 'song 2',
          artist: 'ARTIST 2',
          durationMs: 198500,
        ),
        // Same title and artist but 10 s longer: another recording, not matched.
        scannedSong(
          203,
          relativePath: 'Music/Other/',
          fileName: 'other.mp3',
          title: 'Song 3',
          artist: 'Artist 3',
          durationMs: 210000,
        ),
        // Song 4 is not on this phone.
      ]);
      await newPhone.db.customStatement(
        "UPDATE songs SET path = '/storage/1A2B-3C4D/Music/Test/song 1.mp3' WHERE media_store_id = 201",
      );

      final outcome = await newPhone.service.restore(document);

      expect(outcome.matchedBy[SongMatchKind.folderAndFileName], 1);
      expect(outcome.matchedBy[SongMatchKind.titleArtistLength], 1);
      expect(
        [for (final song in outcome.skips.missingSongs) song.fileName],
        ['song 3.mp3', 'song 4.mp3'],
      );
      expect(outcome.skips.playlistSongs, 1);
      expect(outcome.skips.ratings, 1);
      expect(outcome.skips.plays, 1);
      expect(outcome.skips.tagFixes, 1);
      expect(outcome.skips.favourites, 0);
      final data = await userDataOf(newPhone.db);
      expect((data['playlists']! as List).first, (
        'Road trip',
        DateTime.utc(2026, 1, 2),
        DateTime.utc(2026, 1, 3),
        'song 1.mp3 | song 1.mp3',
      ));
      expect(data['favourites'], {('renamed.mp3', DateTime.utc(2026, 2, 1))});
      // The library-wide fix needs no song and always comes back.
      expect(data['labelFixes'], hasLength(2));
    });

    test('"Mix or one piece?" answers come back like other tag fixes', () async {
      final oldIds = await seedSongs(oldPhone.db, [
        scannedSong(1, fileName: 'Rainy Cafe Jazz Mix.mp3', durationMs: 1500000),
      ]);
      await oldPhone.db
          .into(oldPhone.db.labelFixes)
          .insert(
            LabelFixesCompanion.insert(
              songId: Value(oldIds.single),
              field: LabelField.longFile,
              action: LabelFixAction.set,
              value: const Value('onePiece'),
              createdAt: DateTime.utc(2026, 12, 9),
            ),
          );
      final document = backupFromJson(
        jsonDecode(jsonEncode(backupToJson(await oldPhone.service.snapshot())))
            as Map<String, Object?>,
      );
      final newId = (await seedSongs(newPhone.db, [
        scannedSong(101, fileName: 'Rainy Cafe Jazz Mix.mp3', durationMs: 1500000),
      ])).single;
      await newPhone.service.restore(document);
      final fix = (await newPhone.db.labelQueries.fixesForSong(newId)).single;
      expect(
        (fix.field, fix.action, fix.value),
        (LabelField.longFile, LabelFixAction.set, 'onePiece'),
      );
    });

    test('plays are merged: a play already in the history is not added twice', () async {
      await seedUserData(oldPhone);
      final document = await oldPhone.service.snapshot();

      final first = await oldPhone.service.restore(document);
      expect(first.addedPlayCount, 0, reason: 'the same phone already has both plays');
      final second = await oldPhone.service.restore(document);
      expect(second.addedPlayCount, 0);
      expect(await oldPhone.db.select(oldPhone.db.playEvents).get(), hasLength(2));
    });

    test('nor is one without a key when the backup comes from its file', () async {
      final song = (await seedSongs(oldPhone.db, [scannedSong(1)])).single;
      await seedPlay(oldPhone.db, song, DateTime(2026, 7, 1, 20));
      final file = encodeBackupZip(await oldPhone.service.snapshot());
      for (var restore = 1; restore <= 2; restore++) {
        final outcome = await oldPhone.service.restore(await oldPhone.service.read(file));
        expect(outcome.addedPlayCount, 0, reason: 'restore $restore');
      }
      expect(await oldPhone.db.select(oldPhone.db.playEvents).get(), hasLength(1));
      // On another phone it is added, once.
      await seedSongs(newPhone.db, [scannedSong(1)]);
      for (final added in [1, 0]) {
        final outcome = await newPhone.service.restore(await newPhone.service.read(file));
        expect(outcome.addedPlayCount, added);
      }
    });

    test('Undo restore puts back how things were and takes out the added plays', () async {
      await seedUserData(oldPhone);
      final document = await oldPhone.service.snapshot();
      final newIds = await seedSongs(newPhone.db, [
        for (final n in [1, 2, 3, 4])
          scannedSong(n + 100, fileName: 'song $n.mp3', title: 'Song $n'),
      ]);
      await seedPlaylist(newPhone.db, 'Mine', [newIds[3]]);
      await seedPlay(newPhone.db, newIds[0], DateTime.utc(2026, 11, 1));
      final before = await userDataOf(newPhone.db);

      final outcome = await newPhone.service.restore(document);
      expect(await userDataOf(newPhone.db), isNot(before));
      await newPhone.service.undo(outcome);

      expect(await userDataOf(newPhone.db), before);
      expect(newPhone.store.saved['themeMode'], 'light');
    });

    test('a moved song is found under its new row, and Undo gets the old rows back', () async {
      await seedPlaylist(oldPhone.db, 'Mix', await seedSongs(oldPhone.db, [scannedSong(1)]));
      final document = await oldPhone.service.snapshot();
      // The scan after the move: the old row is kept as missing, the file has a new one.
      final oldRow = (await seedSongs(newPhone.db, [scannedSong(1)])).single;
      await (newPhone.db.update(newPhone.db.songs)..where((song) => song.id.equals(oldRow))).write(
        const SongsCompanion(isMissing: Value(true)),
      );
      final moved = scannedSong(1);
      final newRow = await newPhone.db
          .into(newPhone.db.songs)
          .insert(
            (await newPhone.db.select(newPhone.db.songs).getSingle())
                .toCompanion(false)
                .copyWith(
                  id: const Value.absent(),
                  mediaStoreId: const Value(900),
                  path: Value('/storage/emulated/0/Elsewhere/${moved.fileName}'),
                  relativePath: const Value('Elsewhere/'),
                  isMissing: const Value(false),
                ),
          );
      await seedPlaylist(newPhone.db, 'Before', [oldRow]);
      Future<List<int>> listed() async => [
        for (final entry in await newPhone.db.select(newPhone.db.playlistSongs).get()) entry.songId,
      ];

      final outcome = await newPhone.service.restore(document);
      expect(await listed(), [newRow]);
      await newPhone.service.undo(outcome);
      expect(await listed(), [oldRow]);
    });

    test('a restore deletes no old backup; the next backup does', () async {
      await seedUserData(oldPhone);
      final document = await oldPhone.service.snapshot();
      await seedPlaylist(newPhone.db, 'Mine', []);
      await newPhone.pickFolder();
      final keepCount = newPhone.tuning.keepCount;
      for (var day = 1; day <= keepCount; day++) {
        final name = backupFileName(DateTime(2026, 11, day, 3));
        newPhone.folderFiles.addFile(newPhone.folderUri, name, [1]);
      }
      final names = newPhone.folderFiles.filesByFolder[newPhone.folderUri]!.keys;

      await newPhone.service.restore(document);
      expect(names, hasLength(keepCount + 1));
      expect(names, contains('backup-2026-11-01-0300.zip'));
      await newPhone.service.backUpNow();
      expect(names, hasLength(keepCount));
    });

    test('before a restore, how things are now is saved in the folder', () async {
      await seedUserData(oldPhone);
      final document = await oldPhone.service.snapshot();
      await seedPlaylist(newPhone.db, 'Mine', []);
      await newPhone.pickFolder();
      newPhone.folderFiles.addFile(newPhone.folderUri, 'backup-2026-12-06-0930.zip', [1]);

      await newPhone.service.restore(document);

      expect(newPhone.folderFiles.filesByFolder[newPhone.folderUri]!.keys, {
        'backup-2026-12-06-0930.zip',
        'backup-2026-12-06-0930-before-restore.zip',
      });
    });

    test('a backup without an optional key leaves that part as it is', () async {
      await seedUserData(oldPhone);
      final json = backupToJson(await oldPhone.service.snapshot())
        ..remove('ratings')
        ..remove('settings')
        ..remove('playEvents');
      final zip = ZipEncoder().encodeBytes(
        Archive()..add(ArchiveFile.bytes(backupEntryName, utf8.encode(jsonEncode(json)))),
      );
      final ids = await seedSongs(newPhone.db, [
        for (final n in [1, 2, 3, 4]) scannedSong(n + 100, fileName: 'song $n.mp3'),
      ]);
      await newPhone.db
          .into(newPhone.db.ratings)
          .insert(
            RatingsCompanion.insert(songId: Value(ids[0]), stars: 2, ratedAt: DateTime.utc(2026)),
          );

      await newPhone.service.restore(await newPhone.service.read(zip));

      final data = await userDataOf(newPhone.db);
      expect(data['ratings'], {('song 1.mp3', 2, DateTime.utc(2026))});
      expect(data['plays'], isEmpty);
      expect(newPhone.store.saved['themeMode'], 'light');
      expect(data['playlists'], hasLength(2));
    });
  });

  group('sound settings', () {
    const oldPhoneSound = <String, Object?>{
      'version': 1,
      'outputs': [
        {
          'id': 'bt:Test Buds',
          'name': 'Test Buds',
          'sound': {'bassDb': 4.5},
        },
      ],
    };

    test('go into the backup file and come back on the new phone', () async {
      oldPhone.sound.exportedSettings = oldPhoneSound;
      await seedPlaylist(oldPhone.db, 'Road trip', []);
      await oldPhone.pickFolder();
      await oldPhone.service.backUpNow();

      final document = await newPhone.service.read(await onlyBackupBytes(oldPhone));
      expect(document.soundSettings, oldPhoneSound);
      await newPhone.service.restore(document);

      expect(newPhone.sound.imported, [oldPhoneSound]);
      expect(await newPhone.sound.exportSettings(), oldPhoneSound);
    });

    test('Undo restore puts this phone’s sound settings back', () async {
      const newPhoneSound = <String, Object?>{'version': 1, 'outputs': <Object?>[]};
      newPhone.sound.exportedSettings = newPhoneSound;
      oldPhone.sound.exportedSettings = oldPhoneSound;

      final outcome = await newPhone.service.restore(await oldPhone.service.snapshot());
      await newPhone.service.undo(outcome);

      expect(await newPhone.sound.exportSettings(), newPhoneSound);
    });

    test('a backup without them leaves the sound as it is', () async {
      final json = backupToJson(await oldPhone.service.snapshot())..remove('soundSettings');
      final zip = ZipEncoder().encodeBytes(
        Archive()..add(ArchiveFile.bytes(backupEntryName, utf8.encode(jsonEncode(json)))),
      );
      final document = await newPhone.service.read(zip);
      expect(document.soundSettings, isNull);

      await newPhone.service.restore(document);

      expect(newPhone.sound.imported, isEmpty);
    });

    test('settings Kotlin refuses stop the restore before anything changes', () async {
      final ids = await seedSongs(newPhone.db, [scannedSong(101, fileName: 'song 1.mp3')]);
      await seedPlaylist(newPhone.db, 'Mine', [ids[0]]);
      final before = await userDataOf(newPhone.db);
      final document = await oldPhone.service.snapshot();
      final broken = backupFromJson(backupToJson(document)..['soundSettings'] = {'version': 99});

      await expectLater(newPhone.service.restore(broken), throwsA(isA<PlatformException>()));

      expect(await userDataOf(newPhone.db), before);
      expect(newPhone.store.saved['themeMode'], 'light');
    });

    test('a soundSettings value that is not an object is damaged', () {
      final json = backupToJson(BackupDocument(createdAt: DateTime.utc(2026)))
        ..['soundSettings'] = [1];
      expect(
        () => backupFromJson(json),
        throwsA(
          isA<BackupFileException>().having((e) => e.problem, 'problem', BackupFileProblem.damaged),
        ),
      );
    });
  });

  group('reading a file', () {
    Future<BackupFileProblem?> problemOf(List<int> bytes) async {
      try {
        await newPhone.service.read(Uint8List.fromList(bytes));
        return null;
      } on BackupFileException catch (e) {
        return e.problem;
      }
    }

    Uint8List zipOf(String name, String text) =>
        ZipEncoder().encodeBytes(Archive()..add(ArchiveFile.bytes(name, utf8.encode(text))));

    test('a file that is not a backup, a damaged one and a newer one each say so', () async {
      final good = encodeBackupZip((await oldPhone.service.snapshot()));
      expect(await problemOf(good), isNull);
      expect(await problemOf(utf8.encode('just some text')), BackupFileProblem.notABackup);
      expect(await problemOf(zipOf('photo.jpg', 'x')), BackupFileProblem.notABackup);
      expect(
        await problemOf(zipOf(backupEntryName, '{"format": "other-app"}')),
        BackupFileProblem.notABackup,
      );
      expect(await problemOf(good.sublist(0, good.length ~/ 2)), BackupFileProblem.damaged);
      expect(
        await problemOf(zipOf(backupEntryName, '{"format": "$backupFormatId", "ver')),
        BackupFileProblem.damaged,
      );
      expect(
        await problemOf(
          zipOf(
            backupEntryName,
            '{"format": "$backupFormatId", "version": 1, "createdAt": "2026-01-01T00:00:00Z", "songs": [], "ratings": [{"song": 3, "stars": 4, "ratedAt": "2026-01-01T00:00:00Z"}]}',
          ),
        ),
        BackupFileProblem.damaged,
      );
      expect(
        await problemOf(
          zipOf(
            backupEntryName,
            '{"format": "$backupFormatId", "version": 2, "createdAt": "2026-01-01T00:00:00Z"}',
          ),
        ),
        BackupFileProblem.newerVersion,
      );
    });

    test('a file bigger than the limit is refused before it is unpacked', () async {
      final small = BackupPhone(tuning: const BackupTuning(maxBackupMegabytes: 1));
      addTearDown(small.close);
      final big = zipOf(backupEntryName, ' ' * (1024 * 1024 + 1));
      await expectLater(
        small.service.read(big),
        throwsA(
          isA<BackupFileException>().having((e) => e.problem, 'problem', BackupFileProblem.damaged),
        ),
      );
    });

    test('an entry of a kind this version does not know is skipped, the rest restores', () {
      final document = backupFromJson({
        'format': backupFormatId,
        'version': 1,
        'createdAt': '2026-01-01T00:00:00Z',
        'songs': [],
        'labelFixes': [
          {'field': 'tempoFeel', 'action': 'set', 'createdAt': '2026-01-01T00:00:00Z'},
          {
            'field': 'style',
            'action': 'hide',
            'value': 'Rock',
            'createdAt': '2026-01-01T00:00:00Z',
          },
        ],
      });
      expect(document.labelFixes, hasLength(1));
    });
  });

  group('the backup folder', () {
    test('keeps the newest backups and never deletes other files', () async {
      await seedPlaylist(oldPhone.db, 'Road trip', []);
      await oldPhone.pickFolder();
      final uri = oldPhone.folderUri;
      for (var day = 1; day <= 10; day++) {
        oldPhone.folderFiles.addFile(
          uri,
          'backup-2026-11-${day.toString().padLeft(2, '0')}-0300.zip',
          [day],
        );
      }
      oldPhone.folderFiles.addFile(uri, 'backup-notes.zip', [1]);
      oldPhone.folderFiles.addFile(uri, 'photos.zip', [1]);
      oldPhone.folderFiles.addFile(uri, 'tag-edits.json', [1]);

      await oldPhone.service.backUpNow();

      final names = oldPhone.folderFiles.filesByFolder[uri]!.keys.toSet();
      expect(names, isNot(contains('backup-2026-11-01-0300.zip')));
      expect(names, containsAll(['backup-2026-11-02-0300.zip', 'backup-2026-12-06-0930.zip']));
      expect(names, containsAll(['backup-notes.zip', 'photos.zip', 'tag-edits.json']));
      expect(names.where((n) => n.startsWith('backup-20')), hasLength(10));
    });

    test('backing up notes the time and clears an earlier failure', () async {
      await seedPlaylist(oldPhone.db, 'Road trip', []);
      await oldPhone.pickFolder();
      await oldPhone.service.noteBackupFailed();
      expect((await oldPhone.backupSettings.read()).lastFailedAt, isNotNull);
      await oldPhone.service.backUpNow();
      final settings = await oldPhone.backupSettings.read();
      expect(settings.lastFailedAt, isNull);
      expect(settings.lastBackupAt, DateTime(2026, 12, 6, 9, 30));
    });

    test('without a folder, or with a folder that is gone, nothing is saved', () async {
      await seedPlaylist(oldPhone.db, 'Road trip', []);
      await expectLater(
        oldPhone.service.backUpNow(),
        throwsA(isA<BackupFolderNotChosenException>()),
      );
      await oldPhone.pickFolder();
      oldPhone.folderFiles.unavailableFolders.add(oldPhone.folderUri);
      await expectLater(
        oldPhone.service.backUpNow(),
        throwsA(
          isA<BackupFolderException>().having(
            (e) => e.failure,
            'failure',
            BackupFolderFailure.folderUnavailable,
          ),
        ),
      );
      expect((await oldPhone.backupSettings.read()).lastBackupAt, isNull);
    });
  });

  group('no backup without something new to save', () {
    List<String> fileNames(BackupPhone phone) => [
      ...?phone.folderFiles.filesByFolder[phone.folderUri]?.keys,
    ];

    test(
      'an app that holds nothing of the user\'s writes no file, settings alone neither',
      () async {
        oldPhone.sound.exportedSettings = const {'version': 1, 'outputs': <Object?>[]};
        await oldPhone.keyValues.writeAll({'themeMode': 'dark'});
        await oldPhone.pickFolder();

        final attempt = await oldPhone.service.backUpNow();

        expect(
          attempt,
          isA<BackupSkipped>().having((a) => a.reason, 'reason', BackupSkipReason.nothingToBackUp),
        );
        expect(fileNames(oldPhone), isEmpty);
        final settings = await oldPhone.backupSettings.read();
        expect(settings.lastBackupAt, isNull);
        expect(settings.lastCheckedAt, DateTime(2026, 12, 6, 9, 30));
      },
    );

    test('each kind of the user\'s data is reason enough for a backup', () {
      final at = DateTime.utc(2026);
      const song = BackupSongKey(
        path: '/Music/a.mp3',
        relativePath: 'Music/',
        fileName: 'a.mp3',
        title: 'A',
        artist: 'B',
        album: 'C',
        durationMs: 1000,
      );
      final empty = BackupDocument(
        createdAt: at,
        playlists: const [],
        favourites: const [],
        settings: const {'themeMode': 'dark', EffectsStore.ownSoundsKey: <Object?>[]},
        soundSettings: const {'version': 1},
      );
      expect(holdsUserData(empty), isFalse);
      expect(
        holdsUserData(empty, analysis: const BackupAnalysis([]), chords: const BackupChords([])),
        isFalse,
      );
      final oneOfEach = <String, BackupDocument>{
        'playlist': BackupDocument(
          createdAt: at,
          playlists: [BackupPlaylist(name: 'P', createdAt: at, updatedAt: at, songs: const [])],
        ),
        'smart playlist': BackupDocument(
          createdAt: at,
          smartPlaylists: [
            BackupSmartPlaylist(name: 'S', createdAt: at, updatedAt: at, rules: const []),
          ],
        ),
        'favourite': BackupDocument(
          createdAt: at,
          songs: const [song],
          favourites: [BackupFavourite(song: 0, addedAt: at)],
        ),
        'rating': BackupDocument(
          createdAt: at,
          songs: const [song],
          ratings: [BackupRating(song: 0, stars: 3, ratedAt: at)],
        ),
        'play': BackupDocument(
          createdAt: at,
          songs: const [song],
          playEvents: [
            BackupPlayEvent(song: 0, startedAt: at, playedMs: 1, outcome: PlayOutcome.completed),
          ],
        ),
        'tag fix': BackupDocument(
          createdAt: at,
          labelFixes: [
            BackupLabelFix(field: LabelField.style, action: LabelFixAction.hide, createdAt: at),
          ],
        ),
        'mix or one piece answer': BackupDocument(
          createdAt: at,
          tagFamilyFixes: [
            BackupTagFamilyFix(
              family: TagFamily.instrument,
              action: LabelFixAction.hide,
              createdAt: at,
            ),
          ],
        ),
        'pinned label': BackupDocument(
          createdAt: at,
          pinnedLabels: const [BackupPinnedLabel(kind: LabelKind.style, label: 'Rock')],
        ),
        'chord pick': BackupDocument(
          createdAt: at,
          songs: const [song],
          chordPicks: const [BackupChordPick(song: 0, model: ChordModel.fast)],
        ),
        'own sound': BackupDocument(
          createdAt: at,
          settings: {
            EffectsStore.ownSoundsKey: [
              {'name': 'Gym', 'savedAt': at.toIso8601String(), 'sound': <String, Object?>{}},
            ],
          },
        ),
      };
      for (final MapEntry(:key, :value) in oneOfEach.entries) {
        expect(holdsUserData(value), isTrue, reason: key);
      }
      expect(
        holdsUserData(
          empty,
          analysis: BackupAnalysis([BackupSongAnalysis(song: song, result: fullResult(1))]),
        ),
        isTrue,
        reason: 'song analysis',
      );
      expect(
        holdsUserData(
          empty,
          chords: BackupChords([BackupSongChords(song: song, results: const [])]),
        ),
        isTrue,
        reason: 'saved chords',
      );
    });

    test('nothing changed since the last backup: no new file, and no failure', () async {
      await seedUserData(oldPhone);
      await oldPhone.pickFolder();
      await oldPhone.service.backUpNow();
      await oldPhone.service.noteBackupFailed();
      oldPhone.clock.now = DateTime(2026, 12, 7, 9);

      final attempt = await oldPhone.service.backUpNow();

      expect(
        attempt,
        isA<BackupSkipped>().having((a) => a.reason, 'reason', BackupSkipReason.unchanged),
      );
      expect(fileNames(oldPhone), ['backup-2026-12-06-0930.zip']);
      final settings = await oldPhone.backupSettings.read();
      expect(settings.lastBackupAt, DateTime(2026, 12, 6, 9, 30));
      expect(settings.lastCheckedAt, DateTime(2026, 12, 7, 9));
      expect(settings.lastFailedAt, isNull);
    });

    test('an output that connected again is no change; its sound is', () async {
      Map<String, Object?> sound({required int connectedMs, double bassDb = 0}) => {
        'version': 1,
        'outputs': [
          {
            'id': 'phone',
            'lastConnectedMs': connectedMs,
            'sound': {'bassDb': bassDb},
          },
        ],
      };
      await seedUserData(oldPhone);
      await oldPhone.pickFolder();
      oldPhone.sound.exportedSettings = sound(connectedMs: 1000);
      expect(await oldPhone.service.backUpNow(), isA<BackupWritten>());
      final saved = await oldPhone.service.read(await onlyBackupBytes(oldPhone));
      expect(saved.soundSettings, sound(connectedMs: 1000), reason: 'the file keeps the time');

      oldPhone.clock.now = DateTime(2026, 12, 7, 9);
      oldPhone.sound.exportedSettings = sound(connectedMs: 2000);
      expect(await oldPhone.service.backUpNow(), isA<BackupSkipped>());

      oldPhone.sound.exportedSettings = sound(connectedMs: 2000, bassDb: 3);
      expect(await oldPhone.service.backUpNow(), isA<BackupWritten>());
    });

    test('a change, or the last backup gone from the folder, writes a new file', () async {
      await seedUserData(oldPhone);
      await oldPhone.pickFolder();
      await oldPhone.service.backUpNow();

      oldPhone.clock.now = DateTime(2026, 12, 7, 9);
      await oldPhone.keyValues.writeAll({'themeMode': 'light'});
      expect(await oldPhone.service.backUpNow(), isA<BackupWritten>(), reason: 'a setting changed');

      oldPhone.clock.now = DateTime(2026, 12, 8, 9);
      await oldPhone.folder.deleteFile('backup-2026-12-07-0900.zip');
      expect(await oldPhone.service.backUpNow(), isA<BackupWritten>(), reason: 'the file is gone');
      expect(fileNames(oldPhone), ['backup-2026-12-06-0930.zip', 'backup-2026-12-08-0900.zip']);
    });

    test(
      'before a restore, an app that holds nothing gets no copy; restore and Undo work',
      () async {
        await seedUserData(oldPhone);
        final document = await oldPhone.service.snapshot();
        await newPhone.pickFolder();
        final before = await userDataOf(newPhone.db);

        final outcome = await newPhone.service.restore(document);

        expect(fileNames(newPhone), isEmpty);
        expect((await userDataOf(newPhone.db))['playlists'], isNotEmpty);
        await newPhone.service.undo(outcome);
        expect(await userDataOf(newPhone.db), before);
        expect(newPhone.store.saved['themeMode'], 'light');
      },
    );

    test('before a restore, no copy when the last backup holds the same; Undo works', () async {
      await seedUserData(oldPhone);
      final document = await oldPhone.service.snapshot();
      await seedPlaylist(newPhone.db, 'Mine', []);
      await newPhone.pickFolder();
      await newPhone.service.backUpNow();
      final before = await userDataOf(newPhone.db);
      newPhone.clock.now = DateTime(2026, 12, 6, 10);

      final outcome = await newPhone.service.restore(document);

      expect(fileNames(newPhone), ['backup-2026-12-06-0930.zip']);
      await newPhone.service.undo(outcome);
      expect(await userDataOf(newPhone.db), before);
    });
  });

  group('backup settings', () {
    test('are saved and read back, and a damaged value reads as the default', () async {
      final phone = BackupPhone(
        settings: {
          BackupSettingsStore.intervalKey: 'hourly',
          BackupSettingsStore.isAutomaticKey: 'yes',
        },
      );
      addTearDown(phone.close);
      expect(await phone.backupSettings.read(), const BackupSettings());
      final changed = const BackupSettings().copyWith(
        folder: () => (treeUri: 'content://x', label: 'Backups'),
        isAutomatic: false,
        interval: BackupInterval.weekly,
        lastBackupAt: () => DateTime(2026, 12, 1, 3),
      );
      await phone.backupSettings.save(changed);
      expect(await BackupSettingsStore(phone.keyValues).read(), changed);
    });
  });
}
