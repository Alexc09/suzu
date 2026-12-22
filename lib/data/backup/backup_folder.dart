import 'dart:typed_data';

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

  /// Saves [bytes] as [fileName], replacing a file of that name. Returns the name it was saved
  /// under.
  Future<String> writeFile(String fileName, Uint8List bytes) async =>
      _files.writeFile(await _treeUri(), fileName, bytes);

  /// As [writeFile], with the bytes of the app's own file at [sourcePath].
  Future<String> writeFileFrom(String fileName, String sourcePath) async =>
      _files.writeFileFrom(await _treeUri(), fileName, sourcePath);

  Future<List<FolderFile>> listFiles() async => _files.listFiles(await _treeUri());

  Future<Uint8List> readFile(String fileName) async => _files.readFile(await _treeUri(), fileName);

  Future<void> deleteFile(String fileName) async => _files.deleteFile(await _treeUri(), fileName);
}
