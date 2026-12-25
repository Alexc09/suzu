import '../database/app_database.dart';

/// A playlist name as names are compared: without case and outer spaces (the same rule as the
/// normal playlists' name sheet).
String playlistNameKey(String name) => name.trim().toLowerCase();

bool isPlaylistNameIn(Iterable<String> names, String wanted) =>
    names.map(playlistNameKey).contains(playlistNameKey(wanted));

extension PlaylistNames on AppDatabase {
  /// The names of the normal and the smart playlists: a name is unique across both kinds.
  Future<List<String>> playlistNames({int? exceptPlaylistId, int? exceptSmartPlaylistId}) async => [
    for (final playlist in await playlistQueries.allPlaylists())
      if (playlist.id != exceptPlaylistId) playlist.name,
    for (final playlist in await smartPlaylistQueries.all())
      if (playlist.id != exceptSmartPlaylistId) playlist.name,
  ];
}
