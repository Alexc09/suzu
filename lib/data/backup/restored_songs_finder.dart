import '../../platform/music_folder_rules.dart' show parentFolder;
import '../../platform/song_restore_service.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../queries/backup_queries.dart';
import 'restore_library.dart';
import 'song_restore_result.dart' show RestoreNotFinishedReason;

final RegExp _notMusicFolders = RegExp(
  '/(?:ringtones|notifications|alarms|podcasts|audiobooks|recordings)/',
  caseSensitive: false,
);
final RegExp _musicFolder = RegExp('/music/', caseSensitive: false);

/// Whether Android doesn't count the file at [path] as music because of its folder, so that the library
/// never finds it (Android 13's `ModernMediaScanner.scanItemAudio`). `Music/Podcasts/` is music.
bool isHiddenFromMusic(String path) =>
    _notMusicFolders.hasMatch(path) && !_musicFolder.hasMatch(path);

/// What looking for the restored songs in the library gave.
sealed class RestoredSongsSearch {
  const RestoredSongsSearch();
}

/// Nobody can say what is missing.
class LibraryNotRead extends RestoredSongsSearch {
  const LibraryNotRead(this.reason);
  final RestoreNotFinishedReason reason;
}

class LibraryRead extends RestoredSongsSearch {
  const LibraryRead({required this.missing, required this.switchedOn, required this.keptOff});

  /// They should be in the library and are not.
  final List<PlacedSong> missing;

  /// See [RestoredFolders].
  final Map<String, bool> switchedOn;
  final Set<String> keptOff;
}

/// Gets the songs that a restore brought back into the library.
class RestoredSongsFinder {
  RestoredSongsFinder(this._library, this._db, this._tuning, this._hasMusicAccess);

  final RestoreLibrary _library;
  final AppDatabase _db;
  final BackupTuning _tuning;
  final Future<bool> Function() _hasMusicAccess;

  /// Switches the folders of [placed] on and scans, until nothing is missing but songs at the paths
  /// [agreed]. Android can list a new song late, so it tries a few times. Can throw what the library
  /// throws.
  Future<RestoredSongsSearch> find(List<PlacedSong> placed, {required Set<String> agreed}) async {
    final inMusic = [
      for (final song in placed)
        if (!isHiddenFromMusic(song.pathHere)) song,
    ];
    final ofNewSongs = <String>{};
    final ofSongsHere = <String>{};
    for (final song in inMusic) {
      (song.isNew ? ofNewSongs : ofSongsHere).add(parentFolder(song.pathHere));
    }
    final switchedOn = <String, bool>{};
    for (var scans = 1; ; scans++) {
      if (!await _hasMusicAccess()) {
        return const LibraryNotRead(RestoreNotFinishedReason.noMusicAccess);
      }
      final folders = await _library.switchOn(ofNewSongs: ofNewSongs, ofSongsHere: ofSongsHere);
      folders.switchedOn.forEach(
        (path, wasOff) => switchedOn[path] = wasOff || (switchedOn[path] ?? false),
      );
      switch (await _library.scan()) {
        case RestoreScan.done:
          break;
        case RestoreScan.noMusicAccess:
          return const LibraryNotRead(RestoreNotFinishedReason.noMusicAccess);
        case RestoreScan.failed:
          return const LibraryNotRead(RestoreNotFinishedReason.scanFailed);
      }
      final present = {
        for (final song in await _db.matchableSongs())
          if (!song.isMissing) song.path,
      };
      final missing = [
        for (final song in inMusic)
          if (!present.contains(song.pathHere) &&
              !folders.keptOff.contains(parentFolder(song.pathHere)))
            song,
      ];
      final isEnough = missing.every((song) => agreed.contains(song.pathHere));
      if (isEnough || scans >= _tuning.restoredSongsScans) {
        return LibraryRead(missing: missing, switchedOn: switchedOn, keptOff: folders.keptOff);
      }
      await Future<void>.delayed(_tuning.restoredSongsScanGap);
    }
  }
}
