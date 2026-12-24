import 'dart:math' as math;

import '../config/tuning.dart';
import 'map_kind.dart';

/// Which parts of the big kinds have a neighbourhood of their own, in the order of [MapKind]. It is
/// chosen once each time the map opens; [saved] is the choice of last time, so the town changes
/// little: a part that shows stays until it has nearly no songs.
///
/// [songCounts] are the songs on the map as if every part showed: each song counts for its part
/// (`mapPartOf`), or for its kind when it has none. [notYetCount] are the songs still to analyse.
/// The same input in any order gives the same answer.
List<MapKind> chooseMapParts({
  required Map<MapKind, int> songCounts,
  required int notYetCount,
  required Iterable<MapKind> saved,
  required MusicMapTuning tuning,
}) {
  final counts = _Counts(songCounts);
  final before = {
    for (final part in saved)
      if (part.isPart) part,
  };
  // Shares are divided, never multiplied: 3 of 30 is exactly 0.1, but 0.1 × 30 may not be 3.
  final isMostlyAnalysed =
      counts.onMap > 0 && notYetCount / (counts.onMap + notYetCount) <= tuning.splitMostNotYetShare;
  // Otherwise the first songs analysed would decide the town for good.
  if (!isMostlyAnalysed) return _inOrder(before);

  final room = math.max(0, tuning.mostNeighbourhoods - counts.kindsWithSongs);
  final staying = before.where((part) => counts.of(part) >= tuning.partStaysFromSongs);
  final shown = counts.biggestFirst(staying).take(room).toList();
  final waiting = counts.biggestFirst(
    MapKind.values.where((kind) => !shown.contains(kind) && counts.canShow(kind, tuning)),
  );
  final added = waiting.take(room - shown.length).toList();
  shown.addAll(added);

  final next = waiting.elementAtOrNull(added.length);
  if (next != null && shown.isNotEmpty) {
    final smallest = counts.biggestFirst(shown).last;
    if (counts.of(next) >= counts.of(smallest) * tuning.partSwapTimes) {
      shown
        ..remove(smallest)
        ..add(next);
    }
  }
  return _inOrder(shown);
}

List<MapKind> _inOrder(Iterable<MapKind> parts) =>
    parts.toList()..sort((a, b) => a.index.compareTo(b.index));

/// The songs per part, and per kind with all its parts.
class _Counts {
  _Counts(this._songs) {
    for (final MapEntry(key: kind, value: songs) in _songs.entries) {
      _songsOfKind[kind.base] = (_songsOfKind[kind.base] ?? 0) + songs;
      onMap += songs;
    }
  }

  final Map<MapKind, int> _songs;
  final _songsOfKind = <MapKind, int>{};
  int onMap = 0;

  int get kindsWithSongs => _songsOfKind.values.where((songs) => songs > 0).length;

  int of(MapKind part) => _songs[part] ?? 0;

  /// Equal ones in the order of [MapKind].
  List<MapKind> biggestFirst(Iterable<MapKind> parts) => parts.toList()
    ..sort((a, b) {
      final bySongs = of(b).compareTo(of(a));
      return bySongs != 0 ? bySongs : a.index.compareTo(b.index);
    });

  /// Whether [part] is a part, its kind is big and it is big enough itself.
  bool canShow(MapKind part, MusicMapTuning tuning) {
    if (!part.isPart || of(part) < tuning.partFromSongs) return false;
    final ofKind = _songsOfKind[part.base]!;
    final isKindBig =
        ofKind >= tuning.splitFromSongs &&
        (ofKind / onMap >= tuning.splitFromShare || ofKind >= tuning.splitAlwaysFromSongs);
    return isKindBig && of(part) / ofKind >= tuning.partFromShare;
  }
}
