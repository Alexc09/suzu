/// Pure rules for playlist names (spec §4.8 and §4.29 "New / Rename playlist").
library;

/// Longest playlist name, in characters (the "Name" field's limit).
const int maxPlaylistNameLength = 60;

/// "New playlist", or "New playlist 2", "New playlist 3" … when the name is taken (names
/// compare without case and outer spaces). [numberedName] words a number into a name
/// (`AppLocalizations.playlistsNewNumbered`).
String suggestPlaylistName(
  String baseName,
  String Function(int number) numberedName,
  Iterable<String> existingNames,
) {
  final taken = {for (final name in existingNames) name.trim().toLowerCase()};
  if (!taken.contains(baseName.toLowerCase())) return baseName;
  for (var n = 2; ; n++) {
    final candidate = numberedName(n);
    if (!taken.contains(candidate.toLowerCase())) return candidate;
  }
}

/// Why a typed name can't be saved, or null when it can.
enum PlaylistNameProblem { empty, taken }

/// A playlist name as names are compared: without case and outer spaces.
String comparablePlaylistName(String name) => name.trim().toLowerCase();

/// Checks [typed] against the other playlists' names ([takenNames]; leave out the playlist
/// being renamed, so keeping its own name, or changing only its case, is allowed). The built-in
/// Favourites list counts as taken too: pass its on-screen name in [takenNames].
PlaylistNameProblem? checkPlaylistName(String typed, {Iterable<String> takenNames = const []}) {
  if (typed.trim().isEmpty) return PlaylistNameProblem.empty;
  return existingPlaylistName(typed, takenNames) == null ? null : PlaylistNameProblem.taken;
}

/// The name in [takenNames] that [typed] clashes with, as that playlist is named ("aPL One" for
/// "apl one "), or null when none does.
String? existingPlaylistName(String typed, Iterable<String> takenNames) {
  final wanted = comparablePlaylistName(typed);
  for (final name in takenNames) {
    if (comparablePlaylistName(name) == wanted) return name;
  }
  return null;
}
