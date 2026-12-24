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
