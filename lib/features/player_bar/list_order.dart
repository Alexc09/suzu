import 'dart:math';

/// [upcoming] in the order of the list [listSongIds] it was shuffled from (shuffle turned off).
///
/// A list can hold a song more than once, and each copy goes to its own place. The queue does not
/// know which copy it plays, so the copies in [before] (the songs up to the first of [upcoming],
/// with the one that plays) count as the first ones of the list.
///
/// Songs from elsewhere keep their order after the list. So does another copy of a list's song: one
/// more than the list has, or one of [addedToEndSongIds] whose own copy in the list was played. A
/// song in [before] that is still to come and was not added is the list's own: "Whole library"
/// leaves the songs of the list before in the queue.
List<int> inListOrder(
  List<int> upcoming, {
  required List<int> listSongIds,
  required List<int> before,
  required Set<int> addedToEndSongIds,
}) {
  final wanted = _countsOf(upcoming);
  final placesLeft = <int, List<int>>{};
  for (final (place, id) in listSongIds.indexed) {
    if (wanted.containsKey(id)) (placesLeft[id] ??= []).add(place);
  }
  final played = _countsOf(before);
  for (final MapEntry(key: id, value: places) in placesLeft.entries) {
    final spare = addedToEndSongIds.contains(id) ? places.length : places.length - wanted[id]!;
    places.removeRange(0, max(0, min(spare, played[id] ?? 0)));
  }
  final placed = <({int place, int id})>[];
  for (final (index, id) in upcoming.indexed) {
    final places = placesLeft[id];
    placed.add((
      place: places == null || places.isEmpty ? listSongIds.length + index : places.removeAt(0),
      id: id,
    ));
  }
  // No two have the same place, so the order is the same each time.
  placed.sort((a, b) => a.place.compareTo(b.place));
  return [for (final song in placed) song.id];
}

Map<int, int> _countsOf(List<int> songIds) {
  final counts = <int, int>{};
  for (final id in songIds) {
    counts[id] = (counts[id] ?? 0) + 1;
  }
  return counts;
}
