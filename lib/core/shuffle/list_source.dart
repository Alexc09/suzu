/// What kind of list a song list is, so a shuffle message can say what it shuffles
/// ("6 songs from playlist “Late night”"; design tonal-queue.js sourcePhrase). Features pass it
/// with the list they play or shuffle; a list with no kind says "from “name”".
///
/// The names are saved with the list that is playing: never rename one.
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

  /// One neighbourhood of the music map, or one song played there. The list's key is the name of its
  /// `MapKind`.
  mapKind,

  /// A walk over the music map. The list's key is `MapWalk.listKey`.
  mapWalk,
}
