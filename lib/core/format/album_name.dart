/// Album tags that a downloader wrote instead of a real album (spec §4.4).
/// They count as "Unknown album". This list belongs in an editable file
/// (`assets/config/`); the screen report asks for that move.
const Set<String> junkAlbumTags = {'atoz downloader'};

bool isUnknownAlbum(String album) {
  final trimmed = album.trim();
  return trimmed.isEmpty || junkAlbumTags.contains(trimmed.toLowerCase());
}
