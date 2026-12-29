import 'dart:typed_data';

/// A file directly in the backup folder.
class FolderFile {
  const FolderFile({required this.name, required this.sizeBytes, this.modifiedAt});

  final String name;
  final int sizeBytes;

  /// Null when the storage does not say.
  final DateTime? modifiedAt;

  @override
  bool operator ==(Object other) =>
      other is FolderFile &&
      other.name == name &&
      other.sizeBytes == sizeBytes &&
      other.modifiedAt == modifiedAt;

  @override
  int get hashCode => Object.hash(name, sizeBytes, modifiedAt);

  @override
  String toString() => 'FolderFile($name, $sizeBytes bytes, $modifiedAt)';
}

/// Why a backup folder call failed.
enum BackupFolderFailure {
  /// The name has nothing usable left (empty, `.` or `..`). Nothing was written.
  invalidFileName('invalid-file-name'),

  /// The app lost access to the folder, or the folder is gone (deleted, SD card taken out).
  folderUnavailable('backup-folder-unavailable'),

  /// Writing or deleting a file failed (for example the storage is full).
  writeFailed('backup-write-failed'),

  /// The folder has no file of that name.
  fileNotFound('backup-file-not-found'),

  /// The file is there but could not be read.
  readFailed('backup-read-failed'),

  /// No room for the app's copy of the file (`phoneFullCode`).
  phoneFull('phone-full');

  const BackupFolderFailure(this.platformCode);

  /// The error code the Kotlin side sends (BackupFolderBridge's *_CODE constants).
  final String platformCode;

  static BackupFolderFailure? fromPlatformCode(String code) {
    for (final failure in values) {
      if (failure.platformCode == code) return failure;
    }
    return null;
  }
}

class BackupFolderException implements Exception {
  const BackupFolderException(this.failure, this.message);

  final BackupFolderFailure failure;

  /// Technical detail for logs, not for the screen.
  final String message;

  @override
  String toString() => 'BackupFolderException(${failure.name}): $message';
}

/// Binary files in a folder the user picked with `SystemService.pickExportFolder` (the backup
/// folder). Every call throws [BackupFolderException] on failure.
abstract interface class BackupFolderService {
  /// Writes [bytes] as [fileName] into the folder at [treeUri], replacing a file of that name.
  /// Returns the name it was written under (characters Android rejects become `_`).
  Future<String> writeFile(String treeUri, String fileName, Uint8List bytes);

  /// As [writeFile], with the bytes of the app's own file at [sourcePath], which never go through
  /// memory as a whole.
  Future<String> writeFileFrom(String treeUri, String fileName, String sourcePath);

  /// The files directly in the folder (not its subfolders).
  Future<List<FolderFile>> listFiles(String treeUri);

  /// Copies [fileName] into a file of the app's own and returns its path; the caller deletes it.
  /// Null when it holds more than [maxBytes], of which nothing stays.
  Future<String?> copyFile(String treeUri, String fileName, {required int maxBytes});

  /// Deletes [fileName]; nothing happens when it is not there.
  Future<void> deleteFile(String treeUri, String fileName);
}
