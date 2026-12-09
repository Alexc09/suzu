import '../database/app_database.dart';
import 'backup_document.dart';

/// The saved chords in a backup (docs/backup-format.md › Chords): one entry per song that has any.
class BackupChords {
  const BackupChords(this.songs);

  final List<BackupSongChords> songs;
}

/// One song's chords of one or both models. With its own song key, as the AI results have: a song
/// with nothing else in the backup never counts as "isn't on this phone".
class BackupSongChords {
  const BackupSongChords({required this.song, required this.results});

  final BackupSongKey song;

  /// At most one for each model. Their `songId` says nothing on another phone.
  final List<SongChordsRow> results;
}
