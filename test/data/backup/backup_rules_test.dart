import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/backup/backup_file_names.dart';
import 'package:music_player/data/backup/backup_schedule.dart';
import 'package:music_player/data/backup/backup_song_matcher.dart';
import 'package:music_player/data/settings/backup_settings_store.dart';
import 'package:music_player/platform/backup_folder_service.dart';

void main() {
  group('backup file names', () {
    test('follow the design and never take a name already in the folder', () {
      final time = DateTime(2026, 3, 4, 5, 6);
      expect(backupFileName(time), 'backup-2026-03-04-0506.zip');
      expect(
        backupFileName(
          time,
          takenNames: {'backup-2026-03-04-0506.zip', 'backup-2026-03-04-0506-2.zip'},
        ),
        'backup-2026-03-04-0506-3.zip',
      );
    });

    test('the copy saved before a restore is named and recognised as such', () {
      final time = DateTime(2026, 3, 4, 5, 6);
      final name = backupFileName(time, isBeforeRestore: true);
      expect(name, 'backup-2026-03-04-0506-before-restore.zip');
      expect(
        backupFileName(time, isBeforeRestore: true, takenNames: {name}),
        'backup-2026-03-04-0506-before-restore-2.zip',
      );
      expect(isBackupFileName(name), isTrue);
      expect(isBeforeRestoreBackup(name), isTrue);
      expect(isBeforeRestoreBackup('backup-2026-03-04-0506-before-restore-2.zip'), isTrue);
      expect(isBeforeRestoreBackup('backup-2026-03-04-0506-2.zip'), isFalse);
      expect(backupTimeOf(name), time);
      FolderFile file(String name) => FolderFile(name: name, sizeBytes: 1);
      expect(
        [
          for (final f in backupFilesNewestFirst([
            file('backup-2026-03-04-0506.zip'),
            file('backup-2026-03-04-0506-before-restore-2.zip'),
            file('backup-2026-03-04-0506-3.zip'),
          ]))
            f.name,
        ],
        [
          'backup-2026-03-04-0506-3.zip',
          'backup-2026-03-04-0506-before-restore-2.zip',
          'backup-2026-03-04-0506.zip',
        ],
      );
    });

    test('only the app’s own backups count as backups', () {
      expect(isBackupFileName('backup-2026-03-04-0506.zip'), isTrue);
      expect(isBackupFileName('backup-2026-03-04-0506-2.zip'), isTrue);
      for (final other in [
        'backup-notes.zip',
        'backup-2026-03-04.zip',
        'my backup-2026-03-04-0506.zip',
        'backup-2026-03-04-0506.zip.txt',
      ]) {
        expect(isBackupFileName(other), isFalse, reason: other);
      }
      expect(backupTimeOf('backup-2026-03-04-0506-2.zip'), DateTime(2026, 3, 4, 5, 6));
    });

    test('the oldest backups beyond the count are deleted, newest first by name', () {
      FolderFile file(String name) => FolderFile(name: name, sizeBytes: 1);
      final files = [
        file('backup-2026-01-01-0300.zip'),
        file('backup-2026-01-03-0300.zip'),
        file('backup-2026-01-02-0300.zip'),
        file('backup-2026-01-02-0300-2.zip'),
        file('notes.zip'),
      ];
      expect(backupFilesNewestFirst(files).map((f) => f.name), [
        'backup-2026-01-03-0300.zip',
        'backup-2026-01-02-0300-2.zip',
        'backup-2026-01-02-0300.zip',
        'backup-2026-01-01-0300.zip',
      ]);
      expect(backupFilesToDelete(files, keepCount: 2), [
        'backup-2026-01-02-0300.zip',
        'backup-2026-01-01-0300.zip',
      ]);
    });
  });

  group('automatic backup is due', () {
    final folder = (treeUri: 'content://tree', label: 'Backups');
    final morning = DateTime(2026, 12, 6, 9);

    test('only when it is on and a folder is picked', () {
      expect(isAutomaticBackupDue(const BackupSettings(), morning), isFalse);
      expect(isAutomaticBackupDue(BackupSettings(folder: folder), morning), isTrue);
      expect(
        isAutomaticBackupDue(BackupSettings(folder: folder, isAutomatic: false), morning),
        isFalse,
      );
    });

    test('daily: once per calendar day', () {
      final settings = BackupSettings(folder: folder, lastBackupAt: DateTime(2026, 12, 5, 23, 50));
      expect(isAutomaticBackupDue(settings, DateTime(2026, 12, 5, 23, 59)), isFalse);
      expect(isAutomaticBackupDue(settings, DateTime(2026, 12, 6, 0, 5)), isTrue);
    });

    test('weekly: seven calendar days after the last one', () {
      final settings = BackupSettings(
        folder: folder,
        interval: BackupInterval.weekly,
        lastBackupAt: DateTime(2026, 12, 1, 20),
      );
      expect(isAutomaticBackupDue(settings, DateTime(2026, 12, 7, 23)), isFalse);
      expect(isAutomaticBackupDue(settings, DateTime(2026, 12, 8, 7)), isTrue);
    });
  });

  group('matching backup songs', () {
    const key = BackupSongKey(
      path: '/storage/emulated/0/Music/A/one.mp3',
      relativePath: 'Music/A/',
      fileName: 'one.mp3',
      title: 'One',
      artist: 'Someone',
      album: 'Album',
      durationMs: 200000,
    );
    MatchableSong song(
      int id, {
      String? path,
      String folder = 'Music/B/',
      String name = 'x.mp3',
      String title = 'One',
      int durationMs = 200000,
      bool isMissing = false,
    }) => MatchableSong(
      id: id,
      path: path ?? '/storage/emulated/0/$folder$name',
      relativePath: folder,
      fileName: name,
      title: title,
      artist: 'Someone',
      durationMs: durationMs,
      isMissing: isMissing,
    );

    test('two songs with the same title and length are not guessed between', () {
      final match = matchBackupSongs(
        [key],
        [song(1), song(2, name: 'y.mp3')],
        durationToleranceSeconds: 2,
      );
      expect(match.songIds, [null]);
    });

    test('of two candidates, the one whose file is present wins', () {
      final match = matchBackupSongs(
        [key],
        [song(1, isMissing: true), song(2, name: 'y.mp3')],
        durationToleranceSeconds: 2,
      );
      expect(match.songIds, [2]);
      expect(match.kinds, [SongMatchKind.titleArtistLength]);
    });

    test('folder and file name compare without case or accents', () {
      final match = matchBackupSongs(
        [key],
        [
          song(
            7,
            path: '/storage/1A2B/Music/A/One.MP3',
            folder: 'Music/A/',
            name: 'One.MP3',
            title: 'Other',
          ),
        ],
        durationToleranceSeconds: 2,
      );
      expect(match.songIds, [7]);
      expect(match.kinds, [SongMatchKind.folderAndFileName]);
    });

    test('the length must be within the tolerance', () {
      expect(
        matchBackupSongs([key], [song(1, durationMs: 202000)], durationToleranceSeconds: 2).songIds,
        [1],
      );
      expect(
        matchBackupSongs([key], [song(1, durationMs: 202001)], durationToleranceSeconds: 2).songIds,
        [null],
      );
    });
  });
}
