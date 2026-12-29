import '../../platform/backup_folder_service.dart';
import 'backup_file_names.dart';

/// File names of backups with all songs in them: `full-backup-YYYY-MM-DD-HHMM.zip` in local time,
/// with `-2`, `-3` … when that name was taken. Android's side makes the name (FullBackupSave.kt).
/// The app never deletes such a file, so `backup_file_names.dart` must not know it as a backup.

final RegExp _fullBackupName = RegExp(
  r'^full-backup-(\d{4})-(\d{2})-(\d{2})-(\d{2})(\d{2})(?:-(\d+))?\.zip$',
);

/// Whether [fileName] is a full backup this app made.
bool isFullBackupFileName(String fileName) => _fullBackupName.hasMatch(fileName);

/// The time in a full backup's name (local time), or null for any other file.
DateTime? fullBackupTimeOf(String fileName) {
  final match = _fullBackupName.firstMatch(fileName);
  if (match == null) return null;
  int part(int group) => int.parse(match.group(group)!);
  return DateTime(part(1), part(2), part(3), part(4), part(5));
}

/// The full backups in a folder listing, newest first (by the time in the name, then by the copy
/// number).
List<FolderFile> fullBackupFilesNewestFirst(List<FolderFile> files) {
  int copyOf(String name) => int.tryParse(_fullBackupName.firstMatch(name)?.group(6) ?? '') ?? 1;
  return files.where((file) => isFullBackupFileName(file.name)).toList()..sort((a, b) {
    final byTime = fullBackupTimeOf(b.name)!.compareTo(fullBackupTimeOf(a.name)!);
    return byTime != 0 ? byTime : copyOf(b.name).compareTo(copyOf(a.name));
  });
}

/// The app's backups of both kinds in a folder listing, newest first; of the same minute, the full
/// ones first.
List<FolderFile> allBackupFilesNewestFirst(List<FolderFile> files) {
  final small = backupFilesNewestFirst(files);
  final merged = <FolderFile>[];
  var next = 0;
  for (final full in fullBackupFilesNewestFirst(files)) {
    final time = fullBackupTimeOf(full.name)!;
    while (next < small.length && backupTimeOf(small[next].name)!.isAfter(time)) {
      merged.add(small[next++]);
    }
    merged.add(full);
  }
  return merged..addAll(small.skip(next));
}
