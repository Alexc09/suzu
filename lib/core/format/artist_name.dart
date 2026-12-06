/// Artist tags that stand for "no artist": some taggers and rippers write them, and Android
/// reports `<unknown>`. They count as "Unknown artist" (review R1-B09). Like `junkAlbumTags`,
/// this list belongs in an editable file.
const Set<String> junkArtistTags = {'unknown artist', '<unknown>'};

bool isUnknownArtist(String? artist) {
  final trimmed = artist?.trim() ?? '';
  return trimmed.isEmpty || junkArtistTags.contains(trimmed.toLowerCase());
}

/// [artist] as shown under a song, or [unknownArtist] (`AppLocalizations.unknownArtist`) when it
/// is blank or a "no artist" tag ("Unknown Artist", `<unknown>`).
String shownArtist(String? artist, String unknownArtist) =>
    isUnknownArtist(artist) ? unknownArtist : artist!;
