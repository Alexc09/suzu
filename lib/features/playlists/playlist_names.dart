/// Pure rules for playlist names (spec §4.8 and §4.29 "New / Rename playlist").
library;

/// Longest playlist name, in characters (the "Name" field's limit).
const int maxPlaylistNameLength = 60;

/// "New playlist", or "New playlist 2", "New playlist 3" … when the name is taken (names
/// compare without case and outer spaces).
String suggestPlaylistName(String baseName, Iterable<String> existingNames) {
  final taken = {for (final name in existingNames) name.trim().toLowerCase()};
  if (!taken.contains(baseName.toLowerCase())) return baseName;
  for (var n = 2; ; n++) {
    final candidate = '$baseName $n';
    if (!taken.contains(candidate.toLowerCase())) return candidate;
  }
}

/// Why a typed name can't be saved, or null when it can.
enum PlaylistNameProblem { empty }

PlaylistNameProblem? checkPlaylistName(String typed) =>
    typed.trim().isEmpty ? PlaylistNameProblem.empty : null;
