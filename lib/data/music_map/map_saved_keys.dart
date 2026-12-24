import 'map_kind.dart';
import 'map_walk.dart';
import 'music_map.dart';

/// The neighbourhood that a list saved as [name] (a [MapKind] name) means on [map]: the part's kind
/// when the part has no neighbourhood there now. Null for a name the app does not know. The saved
/// name itself stays: the part may come back.
MapKind? savedMapKind(String name, MusicMap map) {
  final kind = MapKind.values.asNameMap()[name];
  return kind == null || map.songIdsByKind.containsKey(kind) ? kind : kind.base;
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
