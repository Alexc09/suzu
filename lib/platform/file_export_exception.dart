/// Why saving or sharing files failed.
enum FileExportFailure {
  /// A file name has nothing usable left (empty, `.` or `..`), or two names
  /// end up the same. Nothing was written.
  invalidFileName('invalid-file-name'),

  /// The app lost access to the picked folder, or the folder is gone. Pick
  /// the folder again. Nothing was written.
  folderUnavailable('export-folder-unavailable'),

  /// Writing a file failed (for example the storage is full).
  writeFailed('export-write-failed');

  const FileExportFailure(this.platformCode);

  /// The error code the Kotlin side sends (SystemBridge's *_CODE constants).
  final String platformCode;

  static FileExportFailure? fromPlatformCode(String code) {
    for (final failure in values) {
      if (failure.platformCode == code) return failure;
    }
    return null;
  }
}

/// Thrown by [SystemService.saveTextFiles] and [SystemService.shareTextFiles].
class FileExportException implements Exception {
  const FileExportException(
    this.failure,
    this.message, {
    this.savedFileNames = const [],
  });

  final FileExportFailure failure;

  /// Technical detail for logs, not for the screen.
  final String message;

  /// Files written before a [FileExportFailure.writeFailed]; empty otherwise.
  final List<String> savedFileNames;

  @override
  String toString() =>
      'FileExportException(${failure.name}): $message'
      '${savedFileNames.isEmpty ? '' : ' (saved before it failed: $savedFileNames)'}';
}
