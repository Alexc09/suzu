import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_folder.dart';
import 'package:music_player/data/backup/backup_service.dart';
import 'package:music_player/data/backup/backup_zip.dart';
import 'package:music_player/data/backup/full_backup_service.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/platform/backup_folder_service.dart';
import 'package:music_player/platform/fake_full_backup_service.dart';
import 'package:music_player/platform/full_backup_service.dart';

import '../test_kit.dart';
import 'backup_test_kit.dart';

void main() {
  late BackupPhone phone;
  late FakeFullBackupService jobs;
  late FullBackups full;

  FullBackups fullWith(BackupService backups) => FullBackups(
    db: phone.db,
    backups: backups,
    folder: phone.folder,
    jobs: jobs,
    tuning: phone.tuning,
  );

  setUp(() async {
    phone = BackupPhone();
    addTearDown(phone.close);
    await phone.pickFolder();
    jobs = FakeFullBackupService();
    full = fullWith(phone.service);
  });

  Future<List<int>> seedThreeSongs() => seedSongs(phone.db, [
    scannedSong(3, title: 'Three', sizeBytes: 300),
    scannedSong(1, title: 'One', sizeBytes: 100),
    scannedSong(2, title: 'Two', sizeBytes: 5000000000),
  ]);

  List<FileSystemEntity> temporaryFiles() => phone.temporaryFolder.listSync();

  /// [bytes] without the times and the order of the zip: what each file in it holds.
  Map<String, List<int>> contentOf(Uint8List bytes) => {
    for (final file in ZipDecoder().decodeBytes(bytes)) file.name: file.readBytes()!,
  };

  test('hands over the usual backup, every known song, the folder and the limits', () async {
    final ids = await seedThreeSongs();
    await seedPlaylist(phone.db, 'Road trip', ids);
    await phone.db.songQueries.setSongsMissing([ids[0]], isMissing: true);

    expect(await full.start(), FullBackupStart.started);

    final (:request, :smallZip) = jobs.started.single;
    expect(request.treeUri, phone.folderUri);
    expect(
      [for (final song in request.songs) (song.mediaStoreId, song.path, song.title)],
      [
        (1, '/storage/emulated/0/Music/Test/song 1.mp3', 'One'),
        (2, '/storage/emulated/0/Music/Test/song 2.mp3', 'Two'),
        (3, '/storage/emulated/0/Music/Test/song 3.mp3', 'Three'),
      ],
    );
    expect([for (final song in request.songs) song.isMissing], [false, false, true]);
    expect(request.songBytes, 5000000100);
    const tuning = BackupTuning();
    expect(
      (
        request.limits.maxFiles,
        request.limits.maxListBytes,
        request.limits.maxNamePartBytes,
        request.limits.maxNameParts,
      ),
      (
        tuning.maxFullBackupFiles,
        tuning.maxFullBackupListBytes,
        tuning.maxFullBackupNameBytes,
        tuning.maxFullBackupNameParts,
      ),
    );
    expect(request.maxMusicListBytes, tuning.maxFullBackupMusicListBytes);
    expect(temporaryFiles(), isEmpty);
    // The very file "Back up now" saves.
    final saved = (await phone.service.backUpNow()).written;
    expect(contentOf(smallZip), contentOf(phone.savedBytes(saved.fileName)));
  });

  test('changes neither the schedule nor the last saved name, and deletes nothing', () async {
    await seedPlaylist(phone.db, 'Road trip', await seedThreeSongs());
    await phone.service.backUpNow();
    await phone.service.noteBackupFailed();
    for (var day = 1; day <= 20; day++) {
      final name = 'backup-2025-01-${'$day'.padLeft(2, '0')}-0900.zip';
      phone.folderFiles.addFile(phone.folderUri, name, [1]);
    }
    final settings = jsonEncode(await phone.keyValues.readAll());
    final files = await phone.folder.listFiles();
    phone.clock.now = phone.clock.now.add(const Duration(days: 3));

    expect(await full.start(), FullBackupStart.started);
    jobs.end(
      (folder) => FullBackupSaved(
        folder: folder,
        fileName: 'full-backup-2026-12-09-0930.zip',
        songCount: 3,
        sizeBytes: 9,
      ),
    );
    await full.forgetEnd();

    expect(jsonEncode(await phone.keyValues.readAll()), settings);
    expect(await phone.folder.listFiles(), files);
  });

  test('is made when the usual one is unchanged, and when it would hold nothing', () async {
    final ids = await seedThreeSongs();
    expect(await phone.service.backUpNow(), isA<BackupSkipped>());
    expect(await full.start(), FullBackupStart.started);
    expect(contentOf(jobs.started.last.smallZip), contains(backupEntryName));
    await full.stop();

    await seedPlaylist(phone.db, 'Road trip', ids);
    await phone.service.backUpNow();
    expect(await phone.service.backUpNow(), isA<BackupSkipped>());
    expect(await full.start(), FullBackupStart.started);
    final backup = await phone.service.read(jobs.started.last.smallZip);
    expect(backup.playlists!.single.name, 'Road trip');
  });

  test('without a folder or without songs nothing starts', () async {
    expect(await full.start(), FullBackupStart.noSongs);
    final other = BackupPhone();
    addTearDown(other.close);
    final withoutFolder = FullBackups(
      db: other.db,
      backups: other.service,
      folder: other.folder,
      jobs: jobs,
      tuning: other.tuning,
    );
    await expectLater(withoutFolder.start(), throwsA(isA<BackupFolderNotChosenException>()));
    expect(jobs.started, isEmpty);
  });

  test('with every song on a card that is out Android still tries them', () async {
    final ids = await seedThreeSongs();
    await phone.db.songQueries.setSongsMissing(ids, isMissing: true);
    expect(await full.songsSize(), (count: 3, bytes: 5000000400));
    expect(await full.start(), FullBackupStart.started);
    expect(jobs.started.single.request.songs, hasLength(3));
  });

  test('a second one is refused while one runs', () async {
    await seedThreeSongs();
    await full.start();
    expect(await full.start(), FullBackupStart.alreadyRunning);
    expect(jobs.started, hasLength(1));
  });

  test('two started at once: one runs, and the other one leaves no file', () async {
    await seedThreeSongs();
    expect(
      await Future.wait([full.start(), full.start()]),
      unorderedEquals([FullBackupStart.started, FullBackupStart.alreadyRunning]),
    );
    expect(jobs.started, hasLength(1));
    expect(temporaryFiles(), isEmpty);
  });

  test('a start that fails leaves no file', () async {
    await seedThreeSongs();
    jobs.nextStartFailure = const FullBackupException('This is no picked folder');
    await expectLater(full.start(), throwsA(isA<FullBackupException>()));
    expect(temporaryFiles(), isEmpty);
    expect(await full.states.first, isNull);
    expect(await full.start(), FullBackupStart.started);
  });

  test('a small backup that can not be written is a failed write and leaves no file', () async {
    await seedThreeSongs();
    final onFullPhone = fullWith(
      phone.serviceWith(<R>(work) async {
        // The clean-up at the end still works on a full phone.
        final result = await work();
        if (temporaryFiles().isNotEmpty) throw const FileSystemException('No space left on device');
        return result;
      }),
    );
    await expectLater(
      onFullPhone.start(),
      throwsA(
        isA<BackupFolderException>().having(
          (e) => e.failure,
          'failure',
          BackupFolderFailure.writeFailed,
        ),
      ),
    );
    expect(temporaryFiles(), isEmpty);
    expect(jobs.started, isEmpty);
  });

  test('is put together in a real isolate', () async {
    await seedPlaylist(phone.db, 'Road trip', await seedThreeSongs());
    expect(await fullWith(phone.serviceWith(Isolate.run)).start(), FullBackupStart.started);
    final backup = await phone.service.read(jobs.started.single.smallZip);
    expect(backup.playlists!.single.name, 'Road trip');
    expect(temporaryFiles(), isEmpty);
  });

  test('hands on progress and the end, which stays until it was seen', () async {
    await seedThreeSongs();
    final states = <FullBackupState?>[];
    final listening = full.states.listen(states.add);
    addTearDown(listening.cancel);
    await full.start();
    jobs.step(songsDone: 2, percent: 60);
    await full.stop();
    await pumpEventQueue();
    expect(states, [
      isNull,
      isA<FullBackupRunning>().having((s) => s.songCount, 'songCount', 3),
      isA<FullBackupRunning>().having((s) => (s.songsDone, s.percent), 'progress', (2, 60)),
      isA<FullBackupStopped>(),
    ]);
    expect(await full.states.first, isA<FullBackupStopped>());
    await full.forgetEnd();
    expect(await full.states.first, isNull);
  });

  test('says how many songs there are and their size', () async {
    expect(await full.songsSize(), (count: 0, bytes: 0));
    final ids = await seedThreeSongs();
    expect(await full.songsSize(), (count: 3, bytes: 5000000400));
    await phone.db.songQueries.setSongsMissing([ids[2]], isMissing: true);
    expect(await full.songsSize(), (count: 2, bytes: 400));
  });

  test('is off where the platform has none', () {
    expect(full.isAvailable, isTrue);
    jobs.isAvailable = false;
    expect(full.isAvailable, isFalse);
  });
}
