import '../../platform/song_restore_service.dart';
import 'backup_document.dart';
import 'song_restore_result.dart';

/// The titles and artists of a backup's songs, by their path in it. A song with nothing of the user's,
/// no AI results and no chords has only its file name.
class RestoredSongNames {
  RestoredSongNames(BackupDocument document)
    : _keys = {
        if (document.chords case final chords?)
          for (final song in chords.songs) song.song.path: song.song,
        if (document.analysis case final analysis?)
          for (final song in analysis.songs) song.song.path: song.song,
        for (final song in document.songs) song.path: song,
      };

  final Map<String, BackupSongKey> _keys;

  RestoreSongName of(RestoredSong song) {
    final key = _keys[song.path];
    return key == null || key.title.isEmpty
        ? RestoreSongName(path: song.path, title: song.path.split('/').last)
        : RestoreSongName(path: song.path, title: key.title, artist: key.artist);
  }
}
