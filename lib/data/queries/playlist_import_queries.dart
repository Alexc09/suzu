import '../database/app_database.dart';
import '../playlist_import/playlist_song_matcher.dart';

/// Reads for Playlists › Import playlist.
extension PlaylistImportQueries on AppDatabase {
  /// Present songs with only the columns matching needs. Missing files never match.
  Future<List<ImportableSong>> importableSongs() async {
    final query = selectOnly(songs)
      ..addColumns([songs.id, songs.path, songs.relativePath, songs.fileName, songs.durationMs])
      ..where(songs.isMissing.equals(false));
    return [
      for (final row in await query.get())
        ImportableSong(
          songId: row.read(songs.id)!,
          path: row.read(songs.path)!,
          relativePath: row.read(songs.relativePath)!,
          fileName: row.read(songs.fileName)!,
          durationMs: row.read(songs.durationMs)!,
        ),
    ];
  }
}
