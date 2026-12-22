/// One copy of a song in the queue, which can hold a song more than once: the [copy]th from the
/// front, counted from 0, also over the songs already played.
typedef SongCopy = ({int songId, int copy});

/// One place of the queue, with what the user did there.
typedef QueuePlace = ({int songId, bool isPlayNext, bool isAddedToEnd});

/// The copy at [index] of [queue].
SongCopy copyAt(List<int> queue, int index) {
  final songId = queue[index];
  return (songId: songId, copy: queue.take(index).where((id) => id == songId).length);
}

/// The copy that stands at each place of [songIds].
List<SongCopy> copiesIn(Iterable<int> songIds) {
  final counts = <int, int>{};
  return [
    for (final songId in songIds)
      (songId: songId, copy: counts.update(songId, (count) => count + 1, ifAbsent: () => 0)),
  ];
}

/// How many songs right after the current one form the "Added by you" group: the run of upcoming
/// copies that are in [playNextCopies] (spec §6.10).
int addedByYouRunLength({
  required List<int> queueSongIds,
  required int currentIndex,
  required Set<SongCopy> playNextCopies,
}) => playNextCopies.isEmpty
    ? 0
    : copiesIn(queueSongIds).skip(currentIndex + 1).takeWhile(playNextCopies.contains).length;

/// The places of [part] with their songs in the order of [songIds]. Copies of one song are alike,
/// so when only some of them were added by the user, the last ones count as those: turning shuffle
/// off puts them after the list's own.
List<QueuePlace> placesInOrder(List<QueuePlace> part, List<int> songIds) {
  int rank(QueuePlace place) => (place.isPlayNext ? 1 : 0) + (place.isAddedToEnd ? 1 : 0);
  final bySong = <int, List<QueuePlace>>{};
  for (final place in part) {
    (bySong[place.songId] ??= []).add(place);
  }
  for (final places in bySong.values) {
    if (places.length > 1) places.sort((a, b) => rank(b).compareTo(rank(a)));
  }
  // Taken from the back of each list, the ones without a mark first.
  return [for (final songId in songIds) bySong[songId]!.removeLast()];
}
