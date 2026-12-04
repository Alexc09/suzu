/// Who made a song and which album it is on, for the "not twice in a row"
/// rule. Empty strings mean unknown and never count as the same.
class SongGrouping {
  const SongGrouping({required this.artist, required this.album});
  final String artist;
  final String album;

  bool sharesArtistOrAlbumWith(SongGrouping other) =>
      (artist.isNotEmpty && artist == other.artist) ||
      (album.isNotEmpty && album == other.album);
}
