import '../../platform/full_backup_service.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../queries/backup_queries.dart';
import 'backup_folder.dart';
import 'backup_service.dart';

/// What [FullBackups.start] did.
enum FullBackupStart {
  /// The backup runs: [FullBackups.states] tells how far it is, and its end.
  started,

  /// Another full backup is being made; that one goes on.
  alreadyRunning,

  /// The library is empty.
  noSongs,
}

/// Makes backups with all songs in them (docs/backup-format.md): the usual backup file and every song
/// of the library in one zip in the backup folder.
///
/// The schedule of the usual backups never depends on them: a full backup changes none of its times,
/// is not noted as the last saved backup, and deletes no old one.
class FullBackups {
  FullBackups({
    required this._db,
    required this._backups,
    required this._folder,
    required this._jobs,
    required this._tuning,
  });

  final AppDatabase _db;
  final BackupService _backups;
  final BackupFolder _folder;
  final FullBackupService _jobs;
  final BackupTuning _tuning;

  /// False on a platform that can't make them: then no way in shows.
  bool get isAvailable => _jobs.isAvailable;

  /// See [BackupQueries.songFilesSize]. The rest of a full backup is small next to it.
  Future<({int count, int bytes})> songsSize() => _db.songFilesSize();

  /// See [BackupQueries.artistsOfFiles].
  Future<Map<String, String>> artistsOf(List<FullBackupLeftOut> songs) =>
      _db.artistsOfFiles([for (final song in songs) song.path]);

  /// See [FullBackupService.states].
  Stream<FullBackupState?> get states => _jobs.states;

  /// Makes the usual backup file, which takes a moment, and hands it over with all songs. From then
  /// on the work goes on without the app's screen. Throws [BackupFolderNotChosenException],
  /// `BackupFolderException` (the usual backup file can't be written) and [FullBackupException].
  Future<FullBackupStart> start() async {
    final folder = await _folder.chosen();
    if (folder == null) throw const BackupFolderNotChosenException();
    // Only spares the work: [FullBackupService.start] has the last word.
    if (await _jobs.states.first is FullBackupRunning) return FullBackupStart.alreadyRunning;
    final songs = await _db.songFilesForBackup();
    if (songs.isEmpty) return FullBackupStart.noSongs;
    final isStarted = await _backups.withUnsavedFile(
      (path) => _jobs.start(
        FullBackupRequest(
          smallZipPath: path,
          treeUri: folder.treeUri,
          songs: [
            for (final song in songs)
              FullBackupSong(
                mediaStoreId: song.mediaStoreId,
                path: song.path,
                title: song.title,
                isMissing: song.isMissing,
              ),
          ],
          songBytes: songs.fold(0, (sum, song) => song.isMissing ? sum : sum + song.sizeBytes),
          limits: _limits,
          maxMusicListBytes: _tuning.maxFullBackupMusicListBytes,
        ),
      ),
    );
    return isStarted ? FullBackupStart.started : FullBackupStart.alreadyRunning;
  }

  FullBackupLimits get _limits => FullBackupLimits(
    maxFiles: _tuning.maxFullBackupFiles,
    maxListBytes: _tuning.maxFullBackupListBytes,
    maxNamePartBytes: _tuning.maxFullBackupNameBytes,
    maxNameParts: _tuning.maxFullBackupNameParts,
  );

  /// Answers after the end was told. That is still [FullBackupSaved] when the file was already whole.
  Future<void> stop() => _jobs.stop();

  /// The user has seen the end. Nothing happens while a backup runs.
  Future<void> forgetEnd() => _jobs.forgetEnd();
}
