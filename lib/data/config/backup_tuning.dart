part of 'tuning.dart';

/// Settings › Backup and Restore from backup.
class BackupTuning {
  const BackupTuning({
    this.keepCount = 10,
    this.restoreDurationToleranceSeconds = 2,
    this.maxBackupMegabytes = 64,
  });

  factory BackupTuning._read(_Reader r) {
    const d = BackupTuning();
    return BackupTuning(
      keepCount: r.integer('keepCount', d.keepCount, min: 1, max: 1000),
      restoreDurationToleranceSeconds: r.number(
        'restoreDurationToleranceSeconds',
        d.restoreDurationToleranceSeconds,
        min: 0,
        max: 60,
      ),
      maxBackupMegabytes: r.integer('maxBackupMegabytes', d.maxBackupMegabytes, min: 1, max: 1024),
    );
  }

  /// The backup folder keeps this many backups; older `backup-*.zip` files are deleted after
  /// each new backup. Other files in the folder are never touched.
  final int keepCount;

  /// Restoring on another phone: a song whose path and file name are not found is matched by
  /// title and artist when exactly one song of that name is within this many seconds of its
  /// length.
  final double restoreDurationToleranceSeconds;

  /// A backup whose `backup.json` would unpack to more than this is refused as damaged, so a
  /// broken or hostile file can't fill the phone's memory.
  final int maxBackupMegabytes;

  int get maxBackupJsonBytes => maxBackupMegabytes * _bytesPerMegabyte;

  static const int _bytesPerMegabyte = 1024 * 1024;
}
