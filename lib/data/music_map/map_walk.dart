import 'package:flutter/foundation.dart';

import '../config/tuning.dart';
import 'map_kind.dart';

/// One stop of a walk and the songs played there.
@immutable
class MapWalkStop {
  const MapWalkStop(this.kind, this.songIds);

  final MapKind kind;
  final List<int> songIds;
}

/// A walk over the music map: at least two stops, never the same kind twice in a row.
@immutable
class MapWalk {
  const MapWalk(this.stops);

  /// The walk over [stops], without those that have no song. Stops next to each other at the same
  /// place become one. Null when fewer than two remain.
  static MapWalk? of(Iterable<MapWalkStop> stops) {
    final kept = <MapWalkStop>[];
    for (final stop in stops) {
      if (stop.songIds.isEmpty) continue;
      if (kept.lastOrNull case final last? when last.kind == stop.kind) {
        kept.last = MapWalkStop(stop.kind, [...last.songIds, ...stop.songIds]);
      } else {
        kept.add(stop);
      }
    }
    return kept.length < 2 ? null : MapWalk(kept);
  }

  final List<MapWalkStop> stops;

  /// The walk with only the songs that [isThere] says yes to: this one itself when that is all.
  MapWalk? keepOnly(bool Function(int songId) isThere) => songIds.every(isThere)
      ? this
      : MapWalk.of([
          for (final stop in stops) MapWalkStop(stop.kind, stop.songIds.where(isThere).toList()),
        ]);

  /// In no tag of the analysis; a comma is in "Folk, World, & Country".
  static const keySeparator = '|';

  /// All songs in the order they play. No song is in it twice.
  List<int> get songIds => [for (final stop in stops) ...stop.songIds];

  /// How the walk is saved with the list that is playing: "Pop---J-pop|Jazz".
  /// `savedWalkStops` reads it.
  String get listKey => stops.map((stop) => stop.kind.name).join(keySeparator);
}

/// The songs along [stops]. The stops take turns, one song each, until the walk has
/// `tuning.walkSongs` songs or none are left, so a small kind's share goes to the others. The visits
/// of one kind share its songs, most played first.
///
/// A stop without a song of its own is left out: its kind is empty, or has fewer songs than visits.
/// Null when fewer than two stops remain.
MapWalk? buildMapWalk(
  List<MapKind> stops,
  Map<MapKind, List<int>> songIdsByKind,
  MusicMapTuning tuning,
) {
  List<int> songsOf(MapKind kind) => songIdsByKind[kind] ?? const [];

  final kept = <MapKind>[];
  final visits = <MapKind, int>{};
  for (final kind in stops) {
    if (kept.length == tuning.mostWalkStops) break;
    final earlierVisits = visits[kind] ?? 0;
    // Two equal stops can touch when the one between them was left out.
    if (kept.lastOrNull == kind || earlierVisits >= songsOf(kind).length) continue;
    kept.add(kind);
    visits[kind] = earlierVisits + 1;
  }
  if (kept.length < 2) return null;

  final counts = _songsPerStop(kept, {
    for (final kind in visits.keys) kind: songsOf(kind).length,
  }, tuning.walkSongs);
  final used = <MapKind, int>{};
  return MapWalk([
    for (final (i, kind) in kept.indexed)
      MapWalkStop(kind, _next(songsOf(kind), counts[i], used, kind)),
  ]);
}

/// How many songs each stop gets, [total] at most.
List<int> _songsPerStop(List<MapKind> stops, Map<MapKind, int> songsLeft, int total) {
  final counts = List.filled(stops.length, 0);
  var given = 0;
  var gaveOne = true;
  while (gaveOne) {
    gaveOne = false;
    for (final (i, kind) in stops.indexed) {
      if (given == total) return counts;
      final left = songsLeft[kind]!;
      if (left == 0) continue;
      songsLeft[kind] = left - 1;
      counts[i]++;
      given++;
      gaveOne = true;
    }
  }
  return counts;
}

/// The next [count] songs of [kind] after those [used] by its earlier visits.
List<int> _next(List<int> songIds, int count, Map<MapKind, int> used, MapKind kind) {
  final start = used[kind] ?? 0;
  used[kind] = start + count;
  return songIds.sublist(start, start + count);
}
