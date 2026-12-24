import '../../platform/backup_folder_service.dart';
import '../settings/backup_settings_store.dart';

/// Thrown when a file is asked for before the user picked a backup folder.
class BackupFolderNotChosenException implements Exception {
  const BackupFolderNotChosenException();

  @override
  String toString() => 'BackupFolderNotChosenException: no backup folder picked yet';
}

/// The folder the user picked in Settings › Backup, as one small service any feature can use to
/// keep a file there (backups, and for example a list of tag edits). Throws
/// [BackupFolderNotChosenException] when no folder is picked, and [BackupFolderException] when
/// the folder can't be used (gone, no access, storage full).
class BackupFolder {
  BackupFolder(this._files, this._store);

  final BackupFolderService _files;
  final BackupSettingsStore _store;

  /// The picked folder, or null.
  Future<BackupFolderChoice?> chosen() async => (await _store.read()).folder;

  Future<String> _treeUri() async =>
      (await chosen())?.treeUri ?? (throw const BackupFolderNotChosenException());

  /// Saves the app's own file at [sourcePath] as [fileName], replacing a file of that name. Returns
  /// the name it was saved under.
  Future<String> writeFileFrom(String fileName, String sourcePath) async =>
      _files.writeFileFrom(await _treeUri(), fileName, sourcePath);

  Future<List<FolderFile>> listFiles() async => _files.listFiles(await _treeUri());

  /// Copies [fileName] into a file of the app's own and returns its path; the caller deletes it. Null
  /// when it holds more than [maxBytes].
  Future<String?> copyFile(String fileName, {required int maxBytes}) async =>
      _files.copyFile(await _treeUri(), fileName, maxBytes: maxBytes);

  Future<void> deleteFile(String fileName) async => _files.deleteFile(await _treeUri(), fileName);
}
