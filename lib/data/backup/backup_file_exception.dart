/// Why a picked file can't be restored. Nothing was changed in any of these cases.
enum BackupFileProblem {
  /// Not a zip, a zip without `backup.json`, or JSON from something else.
  notABackup,

  /// A backup that can't be read: cut short while copying, or changed by hand.
  damaged,

  /// A backup from a newer version of the app, in a format this version does not know.
  newerVersion,
}

class BackupFileException implements Exception {
  const BackupFileException(this.problem, this.message);

  final BackupFileProblem problem;

  /// Technical detail for logs, not for the screen.
  final String message;

  @override
  String toString() => 'BackupFileException(${problem.name}): $message';
}
