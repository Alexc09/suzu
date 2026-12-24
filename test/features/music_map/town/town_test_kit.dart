import 'dart:ui' show Offset;

import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';

/// A made-up library: songs per kind, in the order of [MapKind].
const madeUpCounts = [120, 24, 60, 45, 140, 50, 66, 64, 30];

MusicMap mapWith(List<int> counts) {
  var nextId = 1;
  return MusicMap(
    songIdsByKind: {
      for (final (i, count) in counts.indexed)
        if (count > 0) MapKind.values[i]: [for (var n = 0; n < count; n++) nextId++],
    },
    notYetSongIds: const [],
    mixSongIds: const [],
  );
}

bool _inside(Offset p, List<Offset> shape) {
  var inside = false;
  for (var i = 0, j = shape.length - 1; i < shape.length; j = i++) {
    final a = shape[i];
    final b = shape[j];
    if ((a.dy > p.dy) != (b.dy > p.dy) &&
        p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) {
      inside = !inside;
    }
  }
  return inside;
}

/// Whether two outlines overlap.
bool outlinesTouch(List<Offset> a, List<Offset> b) =>
    a.any((p) => _inside(p, b)) || b.any((p) => _inside(p, a));
