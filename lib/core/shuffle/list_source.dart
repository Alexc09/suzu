/// What kind of list a song list is, so a shuffle message can say what it shuffles
/// ("6 songs from playlist “Late night”"; design tonal-queue.js sourcePhrase). Features pass it
/// with the list they play or shuffle; a list with no kind says "from “name”".
enum ListSource {
  /// Every song of the library.
  library,
  playlist,
  smartPlaylist,
  mix,
  album,
  artist,
  folder,
  style,
  language,
  mood,
  instrument,

  /// The songs that have a chord progression.
  progression,
  favourites,
  search,
  recentlyPlayed,
  mostPlayed,

  /// Any other list (Stats).
  other,
}
