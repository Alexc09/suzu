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
