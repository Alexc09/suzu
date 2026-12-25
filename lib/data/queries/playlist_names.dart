import '../database/app_database.dart';

/// A playlist name as names are compared: without case and outer spaces (the same rule as the
/// normal playlists' name sheet).
String playlistNameKey(String name) => name.trim().toLowerCase();

bool isPlaylistNameIn(Iterable<String> names, String wanted) =>
    names.map(playlistNameKey).contains(playlistNameKey(wanted));

/// [wanted], or with a number behind it when one of [names] is called so: "Road trip 2".
String freePlaylistName(Iterable<String> names, String wanted) {
  final taken = names.map(playlistNameKey).toSet();
  var name = wanted;
  for (var number = 2; taken.contains(playlistNameKey(name)); number++) {
    name = '$wanted $number';
  }
  return name;
}

extension PlaylistNames on AppDatabase {
  /// The names of the normal and the smart playlists: a name is unique across both kinds.
  Future<List<String>> playlistNames({int? exceptPlaylistId, int? exceptSmartPlaylistId}) async => [
    for (final playlist in await playlistQueries.allPlaylists())
      if (playlist.id != exceptPlaylistId) playlist.name,
    for (final playlist in await smartPlaylistQueries.all())
      if (playlist.id != exceptSmartPlaylistId) playlist.name,
  ];
}
