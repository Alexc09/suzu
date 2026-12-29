import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_file_names.dart';
import 'package:music_player/data/backup/full_backup_file_names.dart';
import 'package:music_player/platform/backup_folder_service.dart';

FolderFile _file(String name) => FolderFile(name: name, sizeBytes: 1);

List<String> _namesOf(List<FolderFile> files) => [for (final file in files) file.name];

void main() {
  const fullBackups = [
    'full-backup-2026-12-29-0905.zip',
    'full-backup-2026-12-29-0905-2.zip',
    'full-backup-2020-01-01-0000.zip',
  ];

  test('knows its own names and their time, and no others', () {
    expect(fullBackups.every(isFullBackupFileName), isTrue);
    expect(fullBackupTimeOf('full-backup-2026-12-29-0905.zip'), DateTime(2026, 12, 29, 9, 5));
    expect(fullBackupTimeOf('full-backup-2026-12-29-0905-12.zip'), DateTime(2026, 12, 29, 9, 5));
    for (final other in [
      'backup-2026-12-29-0905.zip',
      'backup-2026-12-29-0905-before-restore.zip',
      'full-backup-2026-12-29-0905-before-restore.zip',
      'my-full-backup-2026-12-29-0905.zip',
      'full-backup-2026-12-29-0905.zip.part',
      'full-backup-2026-12-29.zip',
      'full-backup.zip',
    ]) {
      expect(isFullBackupFileName(other), isFalse, reason: other);
      expect(fullBackupTimeOf(other), isNull, reason: other);
    }
  });

  test('the small tidy-up never sees a full backup, however old or many', () {
    for (final name in fullBackups) {
      expect(isBackupFileName(name), isFalse, reason: name);
      expect(isBeforeRestoreBackup(name), isFalse, reason: name);
      expect(backupTimeOf(name), isNull, reason: name);
    }
    final files = [
      ...fullBackups.map(_file),
      _file('backup-2026-12-28-0900.zip'),
      _file('backup-2026-12-29-0900.zip'),
    ];
    expect(_namesOf(backupFilesNewestFirst(files)), [
      'backup-2026-12-29-0900.zip',
      'backup-2026-12-28-0900.zip',
    ]);
    // A full backup takes no place of the kept ones either.
    expect(backupFilesToDelete(files, keepCount: 2), isEmpty);
    expect(backupFilesToDelete(files, keepCount: 1), ['backup-2026-12-28-0900.zip']);
  });

  test('both kinds are listed newest first', () {
    final files = [
      for (final name in [
        'backup-2026-12-01-0800.zip',
        'full-backup-2026-12-29-0905.zip',
        'holiday.zip',
        'backup-2026-12-30-0800.zip',
        'full-backup-2026-12-29-0905-10.zip',
        'backup-2026-12-29-0905.zip',
        'full-backup-2026-12-29-0905-2.zip',
        'full-backup-2026-11-30-2359.zip',
      ])
        _file(name),
    ];
    expect(_namesOf(fullBackupFilesNewestFirst(files)), [
      'full-backup-2026-12-29-0905-10.zip',
      'full-backup-2026-12-29-0905-2.zip',
      'full-backup-2026-12-29-0905.zip',
      'full-backup-2026-11-30-2359.zip',
    ]);
    expect(_namesOf(allBackupFilesNewestFirst(files)), [
      'backup-2026-12-30-0800.zip',
      'full-backup-2026-12-29-0905-10.zip',
      'full-backup-2026-12-29-0905-2.zip',
      'full-backup-2026-12-29-0905.zip',
      'backup-2026-12-29-0905.zip',
      'backup-2026-12-01-0800.zip',
      'full-backup-2026-11-30-2359.zip',
    ]);
    expect(allBackupFilesNewestFirst([_file('holiday.zip')]), isEmpty);
  });
}
