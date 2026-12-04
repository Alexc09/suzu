import 'file_match_key.dart';

/// Where a song is on the phone, for matching.
class SongLocation {
  const SongLocation({
    required this.songId,
    required this.relativePath,
    required this.fileName,
  });

  final int songId;

  /// From the storage root, e.g. `Music/K-Pop/`.
  final String relativePath;
  final String fileName;
}

/// Where a saved-tags entry says its file was.
class TaggedLocation {
  const TaggedLocation({required this.relativePath, required this.fileName});

  /// Relative to the tagged music folder, e.g. `K-Pop/`, or empty.
  final String relativePath;
  final String fileName;
}

class SavedTagsMatch {
  const SavedTagsMatch({
    required this.entryIndexBySongId,
    required this.unmatchedEntryIndexes,
    required this.ambiguousEntryIndexes,
  });

  /// Which entry each matched song takes its tags from.
  final Map<int, int> entryIndexBySongId;

  /// Entries no song on the phone matched.
  final List<int> unmatchedEntryIndexes;

  /// Entries that fit more than one song equally well; they are not used,
  /// so a wrong song never gets tags.
  final List<int> ambiguousEntryIndexes;
}

/// Matches saved-tags entries to songs.
///
/// An entry fits a song when the file names are the same and the song's
/// folder ends with the entry's folder (whole folder names only:
/// `Music/K-Pop/` ends with `K-Pop/`, not with `Pop/`). Case, accents and
/// Unicode composition are ignored (see [fileMatchKey]).
///
/// Each song takes the fitting entry with the longest folder. An entry
/// chosen by more than one song is ambiguous and not used.
SavedTagsMatch matchSavedTags(
    List<TaggedLocation> entries, List<SongLocation> songs) {
  final entriesByName = <String, List<int>>{};
  for (var i = 0; i < entries.length; i++) {
    (entriesByName[fileMatchKey(entries[i].fileName)] ??= []).add(i);
  }
  final entryFolderKeys = [
    for (final entry in entries) _folderKey(entry.relativePath),
  ];

  final songIdsByEntry = <int, List<int>>{};
  for (final song in songs) {
    final candidates = entriesByName[fileMatchKey(song.fileName)];
    if (candidates == null) continue;
    final songFolder = _folderKey(song.relativePath);
    int? best;
    for (final entryIndex in candidates) {
      final entryFolder = entryFolderKeys[entryIndex];
      final fits = entryFolder.isEmpty ||
          songFolder == entryFolder ||
          songFolder.endsWith('/$entryFolder');
      // Ties keep the first entry: two entries with the same folder and
      // name describe the same file.
      if (fits &&
          (best == null ||
              entryFolder.length > entryFolderKeys[best].length)) {
        best = entryIndex;
      }
    }
    if (best != null) (songIdsByEntry[best] ??= []).add(song.songId);
  }

  final entryIndexBySongId = <int, int>{};
  final ambiguous = <int>[];
  final unmatched = <int>[];
  for (var i = 0; i < entries.length; i++) {
    final songIds = songIdsByEntry[i];
    if (songIds == null) {
      unmatched.add(i);
    } else if (songIds.length > 1) {
      ambiguous.add(i);
    } else {
      entryIndexBySongId[songIds.single] = i;
    }
  }
  return SavedTagsMatch(
    entryIndexBySongId: entryIndexBySongId,
    unmatchedEntryIndexes: unmatched,
    ambiguousEntryIndexes: ambiguous,
  );
}

/// Folder key without leading or trailing slashes.
String _folderKey(String relativePath) {
  final key = fileMatchKey(relativePath.replaceAll('\\', '/'));
  return key.split('/').where((part) => part.isNotEmpty).join('/');
}
