import 'map_kind.dart';
import 'map_walk.dart';
import 'music_map.dart';

/// The neighbourhood that a list saved as [name] ([MapKind.name]) means on [map]: the style's genre
/// when the style has no place there now. Null for a name without a known genre. The saved name
/// itself stays: the style may get its place back.
MapKind? savedMapKind(String name, MusicMap map) {
  final kind = MapKind(name);
  if (map.songIdsByKind.containsKey(kind)) return kind;
  return kind.isKnown ? kind.base : null;
}

/// The stops of the walk saved as [listKey] ([MapWalk.listKey]), each as in [savedMapKind]. Unknown
/// names are left out, and stops next to each other that are the same place now become one, so fewer
/// than two may remain.
List<MapKind> savedWalkStops(String listKey, MusicMap map) {
  final stops = <MapKind>[];
  for (final name in listKey.split(MapWalk.keySeparator)) {
    final kind = savedMapKind(name, map);
    if (kind != null && kind != stops.lastOrNull) stops.add(kind);
  }
  return stops;
}

/// [walk] on the [map] of now: a stop at a place without songs now is left out, and one at a style
/// without a place goes to its genre. The walk itself when nothing changes; null when fewer than two
/// stops remain.
MapWalk? walkOnMap(MapWalk walk, MusicMap map) {
  if (walk.stops.every((stop) => map.songIdsOf(stop.kind).isNotEmpty)) return walk;
  return MapWalk.of([
    for (final stop in walk.stops)
      if (savedMapKind(stop.kind.name, map) case final kind? when map.songIdsOf(kind).isNotEmpty)
        MapWalkStop(kind, stop.songIds),
  ]);
}

/// Whether [listKey] is of a walk ([MapWalk.listKey]) and not of one neighbourhood: it names two
/// places or more that the app knows.
bool isWalkKey(String? listKey) =>
    listKey != null &&
    listKey.split(MapWalk.keySeparator).where((name) => MapKind(name).isKnown).length > 1;

/// The walk saved as [listKey] with [songIds], all its songs in order, on the [map] of now. Which
/// song belongs to which stop is not saved: each goes to the stop where the map has it, in order.
/// A place without songs now is no stop. Null when fewer than two stops remain.
MapWalk? savedWalk(String listKey, List<int> songIds, MusicMap map) {
  final stops = savedWalkStops(
    listKey,
    map,
  ).where((kind) => map.songIdsOf(kind).isNotEmpty).toList();
  if (stops.isEmpty) return null;
  final wanted = songIds.toSet();
  final kindOfSong = {
    for (final MapEntry(key: kind, value: ids) in map.songIdsByKind.entries)
      for (final id in ids)
        if (wanted.contains(id)) id: kind,
  };
  final stopOfSong = _stopOfEachSong(stops, [for (final id in songIds) kindOfSong[id]]);
  final songsOfStop = [for (final _ in stops) <int>[]];
  for (final (i, id) in songIds.indexed) {
    songsOfStop[stopOfSong[i]].add(id);
  }
  return MapWalk.of([for (final (i, kind) in stops.indexed) MapWalkStop(kind, songsOfStop[i])]);
}

const _samePlace = 2;

/// A style that got a neighbourhood of its own since the walk was saved.
const _sameKind = 1;

/// The stop of each song, never going back, so that most songs are at their own place and no stop
/// stays empty while there are enough songs. A song may have moved on the map since.
List<int> _stopOfEachSong(List<MapKind> stops, List<MapKind?> songKinds) {
  if (songKinds.isEmpty) return const [];
  // One empty stop costs more than all songs at their own place can win.
  final emptyStop = _samePlace * songKinds.length + 1;
  int fit(MapKind? song, MapKind stop) => song == stop
      ? _samePlace
      : song?.base == stop.base
      ? _sameKind
      : 0;

  // The best score with the song so far at each stop, and the stop of the song before it then.
  var scores = <int>[];
  final cameFrom = <List<int>>[];
  for (final kind in songKinds) {
    final next = <int>[];
    final from = <int>[];
    for (final (stop, stopKind) in stops.indexed) {
      var best = scores.isEmpty ? -emptyStop * stop : scores[stop];
      var bestFrom = stop;
      if (scores.isNotEmpty) {
        for (var earlier = 0; earlier < stop; earlier++) {
          final score = scores[earlier] - emptyStop * (stop - earlier - 1);
          if (score > best) (best, bestFrom) = (score, earlier);
        }
      }
      next.add(best + fit(kind, stopKind));
      from.add(bestFrom);
    }
    scores = next;
    cameFrom.add(from);
  }

  int endScore(int stop) => scores[stop] - emptyStop * (stops.length - 1 - stop);
  var stop = 0;
  for (var other = 1; other < stops.length; other++) {
    if (endScore(other) > endScore(stop)) stop = other;
  }
  final stopOfSong = List.filled(songKinds.length, 0);
  for (var song = songKinds.length - 1; song >= 0; song--) {
    stopOfSong[song] = stop;
    stop = cameFrom[song][stop];
  }
  return stopOfSong;
}
