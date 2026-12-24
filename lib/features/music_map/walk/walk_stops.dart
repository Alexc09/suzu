import '../../../data/music_map/map_kind.dart';

/// [stops] with [kind] after them. The last stop can't come twice in a row.
List<MapKind> withStop(List<MapKind> stops, MapKind kind) =>
    stops.lastOrNull == kind ? stops : [...stops, kind];

/// [stops] without the one at [index]. Two equal stops that touch then become one.
List<MapKind> withoutStop(List<MapKind> stops, int index) {
  final kept = <MapKind>[];
  for (final (i, kind) in stops.indexed) {
    if (i != index && kept.lastOrNull != kind) kept.add(kind);
  }
  return kept;
}
