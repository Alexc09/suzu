import 'dart:math';

import '../../core/queue/song_copies.dart';

/// The queue around the song that plays, as a shuffle change sees it.
class QueueSections {
  const QueueSections({
    required this.heard,
    required this.playing,
    required this.next,
    required this.upcoming,
  });

  /// [nextCount] songs right after the one at [currentIndex] were put there with Play next.
  factory QueueSections.of(
    List<QueuePlace> places, {
    required int currentIndex,
    required int nextCount,
  }) {
    final firstUpcoming = currentIndex + 1 + nextCount;
    return QueueSections(
      heard: places.sublist(0, currentIndex),
      playing: places[currentIndex],
      next: places.sublist(currentIndex + 1, firstUpcoming),
      upcoming: places.sublist(firstUpcoming),
    );
  }

  /// The songs before the one that plays.
  final List<QueuePlace> heard;
  final QueuePlace playing;

  /// The songs put to play next, right after it. They stay where they are.
  final List<QueuePlace> next;
  final List<QueuePlace> upcoming;

  int get currentIndex => heard.length;
  int get firstUpcomingIndex => heard.length + 1 + next.length;
}

/// What stands before the song that plays, and what comes after the songs put to play next.
typedef SongsAround = ({List<QueuePlace> before, List<QueuePlace> upcoming});

/// Shuffle switched on: every other song of the list [listSongIds] comes, also the ones before the
/// song that plays. `upcoming` is still to be put in a shuffled order.
///
/// Only songs that are in the queue: what the user removed stays away. The song that plays and the
/// ones put to play next stand for their copy in the list; a song added to the end is one more.
/// Heard songs from outside the list stay before the song that plays. A heard copy more than the
/// list has is left out.
SongsAround wholeListToMix(QueueSections queue, List<int> listSongIds) {
  final missing = _countsOf(listSongIds);
  final isInList = missing.keys.toSet().contains;
  for (final place in [
    queue.playing,
    ...queue.next,
    ...queue.upcoming.where((place) => !place.isAddedToEnd),
  ]) {
    _takeOne(missing, place.songId);
  }
  return (
    before: _heardFromElsewhere(queue, isInList),
    upcoming: [
      for (final place in queue.heard)
        if (_takeOne(missing, place.songId)) _unmarked(place.songId),
      ...queue.upcoming,
    ],
  );
}

/// Shuffle switched off: the songs of the list [listSongIds] in its own order around the song that
/// plays, the earlier ones before it and the later ones after it.
///
/// - In a list that has the song more than once, the copies heard before it count as the first ones.
/// - A song from outside the list plays on from the last song of the list heard before it; with none
///   heard, the whole list follows.
/// - The songs put to play next stand for their copy in the list, as the song that plays does.
/// - Songs from elsewhere, songs added to the end and copies more than the list has come after the
///   list, in the order they have. Heard ones as in [wholeListToMix].
SongsAround inListOrder(QueueSections queue, List<int> listSongIds) {
  final freePlaces = <int, List<int>>{};
  for (final (place, id) in listSongIds.indexed) {
    (freePlaces[id] ??= []).add(place);
  }
  final isInList = freePlaces.keys.toSet().contains;
  final heardCounts = _countsOf(queue.heard.map((place) => place.songId));

  // The list goes on after this place.
  var playingPlace = -1;
  if (freePlaces[queue.playing.songId] case final places?) {
    final copy = min(heardCounts[queue.playing.songId] ?? 0, places.length - 1);
    playingPlace = places.removeAt(copy);
  } else {
    for (final heard in queue.heard.reversed) {
      final places = freePlaces[heard.songId];
      if (places == null) continue;
      playingPlace = places[min(heardCounts[heard.songId]!, places.length) - 1];
      break;
    }
  }
  for (final next in queue.next) {
    final places = freePlaces[next.songId];
    if (places == null || places.isEmpty) continue;
    // Play next takes the nearest copy that still comes.
    final nearest = places.indexWhere((place) => place > playingPlace);
    places.removeAt(max(0, nearest));
  }

  final own = <int, List<QueuePlace>>{};
  final others = <QueuePlace>[];
  for (final place in queue.upcoming) {
    final songs = own[place.songId] ??= [];
    final hasPlace = songs.length < (freePlaces[place.songId]?.length ?? 0);
    (hasPlace && !place.isAddedToEnd ? songs : others).add(place);
  }
  final placed = <({int place, QueuePlace song})>[];
  for (final MapEntry(key: id, value: places) in freePlaces.entries) {
    final upcoming = own[id] ?? const [];
    final heardCount = min(heardCounts[id] ?? 0, places.length - upcoming.length);
    final songs = [for (var i = 0; i < heardCount; i++) _unmarked(id), ...upcoming];
    for (final (index, song) in songs.indexed) {
      placed.add((place: places[index], song: song));
    }
  }
  // No two have the same place, so the order is the same each time.
  placed.sort((a, b) => a.place.compareTo(b.place));

  final after = [
    for (final (:place, :song) in placed)
      if (place > playingPlace) song,
  ];
  var lastSongId = [queue.playing, ...queue.next, ...after].last.songId;
  for (final other in others) {
    // The user plays the copy they added; the list's own does not follow right after it.
    final isRepeat = other.songId == lastSongId && !other.isAddedToEnd && isInList(other.songId);
    if (isRepeat) continue;
    after.add(other);
    lastSongId = other.songId;
  }
  return (
    before: [
      ..._heardFromElsewhere(queue, isInList),
      for (final (:place, :song) in placed)
        if (place <= playingPlace) _unmarked(song.songId),
    ],
    upcoming: after,
  );
}

/// The heard songs that are not in the list. Without the list's songs between them, one can stand
/// beside its own copy: then only one stays.
List<QueuePlace> _heardFromElsewhere(QueueSections queue, bool Function(int songId) isInList) {
  final heard = <QueuePlace>[];
  for (final place in queue.heard) {
    if (isInList(place.songId) || heard.lastOrNull?.songId == place.songId) continue;
    heard.add(place);
  }
  if (heard.lastOrNull?.songId == queue.playing.songId) heard.removeLast();
  return heard;
}

QueuePlace _unmarked(int songId) => (songId: songId, isPlayNext: false, isAddedToEnd: false);

/// Takes one of [songId] out of [counts]; false when there is none left.
bool _takeOne(Map<int, int> counts, int songId) {
  final count = counts[songId] ?? 0;
  if (count == 0) return false;
  counts[songId] = count - 1;
  return true;
}

Map<int, int> _countsOf(Iterable<int> songIds) {
  final counts = <int, int>{};
  for (final id in songIds) {
    counts[id] = (counts[id] ?? 0) + 1;
  }
  return counts;
}
