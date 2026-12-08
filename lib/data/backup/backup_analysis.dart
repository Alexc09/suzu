import '../database/app_database.dart';
import 'backup_document.dart';
import 'backup_song_matcher.dart';

/// The AI results in a backup (docs/backup-format.md › AI results): one entry per analysed song,
/// all made by this app's tagging model.
class BackupAnalysis {
  const BackupAnalysis(this.songs);

  final List<BackupSongAnalysis> songs;
}

/// One song's AI results, with its own song key: these songs are not in [BackupDocument.songs], so
/// a song that has nothing else in the backup never counts as "isn't on this phone".
class BackupSongAnalysis {
  const BackupSongAnalysis({required this.song, required this.result});

  final BackupSongKey song;

  /// Every column, embedding included. Its `songId` says nothing on another phone.
  final SongAnalysisRow result;
}

/// Which of the backup's [keys] each song on this phone gets its results from: the place in [keys]
/// by song id. Songs are found as in the rest of a restore, but the length must fit however a song
/// is found: a trimmed or replaced file sounds different and is analysed afresh. When several
/// backup songs are found as one song, the surest kind of match wins, then the first. Pure: runs in
/// a background isolate.
Map<int, int> matchBackupAnalysis(
  List<BackupSongKey> keys,
  List<MatchableSong> presentSongs, {
  required double durationToleranceSeconds,
}) {
  final match = matchBackupSongs(
    keys,
    presentSongs,
    durationToleranceSeconds: durationToleranceSeconds,
    isLengthAlwaysChecked: true,
  );
  final placeBySongId = <int, int>{};
  for (final (place, songId) in match.songIds.indexed) {
    if (songId == null) continue;
    final earlier = placeBySongId[songId];
    if (earlier == null || match.kinds[place]!.index < match.kinds[earlier]!.index) {
      placeBySongId[songId] = place;
    }
  }
  return placeBySongId;
}
