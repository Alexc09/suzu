import '../../platform/backup_folder_service.dart';

/// Backup file names (design): `backup-YYYY-MM-DD-HHMM.zip` in local time, with `-2`, `-3` …
/// added when that name is already in the folder, so a backup never replaces another file.

final RegExp _backupName = RegExp(
  r'^backup-(\d{4})-(\d{2})-(\d{2})-(\d{2})(\d{2})(?:-(\d+))?\.zip$',
);

String _two(int value) => value.toString().padLeft(2, '0');

/// The first name for a backup made at [localTime] that is not in [takenNames].
String backupFileName(DateTime localTime, {Set<String> takenNames = const {}}) {
  final t = localTime;
  final stem = 'backup-${t.year}-${_two(t.month)}-${_two(t.day)}-${_two(t.hour)}${_two(t.minute)}';
  var name = '$stem.zip';
  for (var copy = 2; takenNames.contains(name); copy++) {
    name = '$stem-$copy.zip';
  }
  return name;
}

/// Whether [fileName] is a backup this app made (the only files it ever deletes).
bool isBackupFileName(String fileName) => _backupName.hasMatch(fileName);

/// The time in a backup's name (local time), or null for any other file.
DateTime? backupTimeOf(String fileName) {
  final match = _backupName.firstMatch(fileName);
  if (match == null) return null;
  int part(int group) => int.parse(match.group(group)!);
  return DateTime(part(1), part(2), part(3), part(4), part(5));
}

/// The app's backups in a folder listing, newest first (by the time in the name, then by the
/// copy number, so the order is the same every time).
List<FolderFile> backupFilesNewestFirst(List<FolderFile> files) {
  int copyOf(String name) => int.tryParse(_backupName.firstMatch(name)?.group(6) ?? '') ?? 1;
  return files.where((file) => isBackupFileName(file.name)).toList()..sort((a, b) {
    final byTime = backupTimeOf(b.name)!.compareTo(backupTimeOf(a.name)!);
    return byTime != 0 ? byTime : copyOf(b.name).compareTo(copyOf(a.name));
  });
}

/// The backups to delete so only the newest [keepCount] stay. Never names any other file.
List<String> backupFilesToDelete(List<FolderFile> files, {required int keepCount}) => [
  for (final file in backupFilesNewestFirst(files).skip(keepCount)) file.name,
];
