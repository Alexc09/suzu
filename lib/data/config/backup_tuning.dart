part of 'tuning.dart';

/// Settings › Backup and Restore from backup.
class BackupTuning {
  const BackupTuning({
    this.keepCount = 10,
    this.restoreDurationToleranceSeconds = 2,
    this.maxBackupMegabytes = 64,
    this.maxAnalysisMegabytes = 128,
    this.maxChordsMegabytes = 64,
    this.maxFullBackupFiles = 200000,
    this.maxFullBackupListMegabytes = 64,
    this.maxFullBackupNameBytes = 255,
    this.maxFullBackupNameParts = 32,
    this.maxFullBackupMusicListMegabytes = 64,
    this.restoredSongsScans = 10,
    this.restoredSongsScanGapSeconds = 3,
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
      maxAnalysisMegabytes: r.integer(
        'maxAnalysisMegabytes',
        d.maxAnalysisMegabytes,
        min: 1,
        max: 1024,
      ),
      maxChordsMegabytes: r.integer('maxChordsMegabytes', d.maxChordsMegabytes, min: 1, max: 1024),
      maxFullBackupFiles: r.integer(
        'maxFullBackupFiles',
        d.maxFullBackupFiles,
        min: 1000,
        max: 1000000,
      ),
      maxFullBackupListMegabytes: r.integer(
        'maxFullBackupListMegabytes',
        d.maxFullBackupListMegabytes,
        min: 1,
        max: 256,
      ),
      maxFullBackupNameBytes: r.integer(
        'maxFullBackupNameBytes',
        d.maxFullBackupNameBytes,
        min: 64,
        max: 255,
      ),
      maxFullBackupNameParts: r.integer(
        'maxFullBackupNameParts',
        d.maxFullBackupNameParts,
        min: 8,
        max: 128,
      ),
      maxFullBackupMusicListMegabytes: r.integer(
        'maxFullBackupMusicListMegabytes',
        d.maxFullBackupMusicListMegabytes,
        min: 1,
        max: 256,
      ),
      restoredSongsScans: r.integer('restoredSongsScans', d.restoredSongsScans, min: 1, max: 100),
      restoredSongsScanGapSeconds: r.integer(
        'restoredSongsScanGapSeconds',
        d.restoredSongsScanGapSeconds,
        min: 1,
        max: 60,
      ),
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

  /// The same for a backup's AI results (`analysis.json` and `embeddings.bin` together). Bigger
  /// ones are left out and the rest restores; a new backup stops adding songs' results there.
  final int maxAnalysisMegabytes;

  /// The same for a backup's saved chords (`chords.json`).
  final int maxChordsMegabytes;

  /// A backup with the songs in it holds at most this many files, when it is written and read. The
  /// phone's side gets this and the next three with each backup.
  final int maxFullBackupFiles;

  /// The same for the size of its zip's list of files.
  final int maxFullBackupListMegabytes;

  /// The longest name of one file or folder in it. Android's storage allows 255.
  final int maxFullBackupNameBytes;

  /// How many folders are above each other in it at most, counted with the file itself.
  final int maxFullBackupNameParts;

  /// The largest list of songs (`music.json`) in it.
  final int maxFullBackupMusicListMegabytes;

  /// How often a restore scans for the songs it brought back, before it says which ones are missing.
  final int restoredSongsScans;

  /// The wait between two of those scans: Android can list a new song late.
  final int restoredSongsScanGapSeconds;

  Duration get restoredSongsScanGap => Duration(seconds: restoredSongsScanGapSeconds);

  int get maxBackupJsonBytes => maxBackupMegabytes * _bytesPerMegabyte;

  int get maxAnalysisBytes => maxAnalysisMegabytes * _bytesPerMegabyte;

  int get maxChordsBytes => maxChordsMegabytes * _bytesPerMegabyte;

  int get maxFullBackupListBytes => maxFullBackupListMegabytes * _bytesPerMegabyte;

  int get maxFullBackupMusicListBytes => maxFullBackupMusicListMegabytes * _bytesPerMegabyte;

  /// No backup file without songs is bigger: its parts unpack to no more than this, and are zipped.
  int get maxFileBytes => maxBackupJsonBytes + maxAnalysisBytes + maxChordsBytes;

  static const int _bytesPerMegabyte = 1024 * 1024;
}
