import '../config/tuning.dart';
import 'map_kind.dart';

/// Which parts have a neighbourhood of their own, in the order of [MapKind]. The share of the songs
/// on the map decides, however big the part's kind is, so that the rule fits a library of any size.
///
/// It is chosen once each time the map opens; [saved] is the choice of last time, so the town changes
/// little: a part that shows stays with fewer songs than it needed to appear.
///
/// [songCounts] are the songs on the map as if every part showed: each song counts for its part
/// (`mapPartOf`), or for its kind when it has none. [notYetCount] are the songs still to analyse.
/// The same input in any order gives the same answer, and that answer as [saved] gives it again.
List<MapKind> chooseMapParts({
  required Map<MapKind, int> songCounts,
  required int notYetCount,
  required Iterable<MapKind> saved,
  required MusicMapTuning tuning,
}) {
  final onMap = songCounts.values.fold(0, (sum, songs) => sum + songs);
  final before = saved.where((kind) => kind.isPart).toSet();
  // Shares are divided, never multiplied: 7 of 100 is exactly 0.07, but 0.07 × 100 is more than 7.
  final isMostlyAnalysed =
      onMap > 0 && notYetCount / (onMap + notYetCount) <= tuning.splitMostNotYetShare;
  // Otherwise the first songs analysed would decide the town for good.
  if (!isMostlyAnalysed) return _inOrder(before);

  int songsOf(MapKind part) => songCounts[part] ?? 0;
  // Equal ones in the order of MapKind.
  List<MapKind> biggestFirst(Iterable<MapKind> parts) => parts.toList()
    ..sort((a, b) {
      final bySongs = songsOf(b).compareTo(songsOf(a));
      return bySongs != 0 ? bySongs : a.index.compareTo(b.index);
    });
  bool has(MapKind part, {required int songs, required double share}) =>
      songsOf(part) >= songs && songsOf(part) / onMap >= share;

  final staying = before.where(
    (part) => has(part, songs: tuning.partStaysFromSongs, share: tuning.partStaysFromShare),
  );
  final bigEnough = biggestFirst(
    MapKind.values.where(
      (kind) => kind.isPart && has(kind, songs: tuning.partFromSongs, share: tuning.partFromShare),
    ),
  );

  final shown = <MapKind>{};
  // A kind whose songs are all in parts that show takes no place.
  Set<MapKind> placesWith(Set<MapKind> parts) => {
    for (final MapEntry(key: kind, value: songs) in songCounts.entries)
      if (songs > 0) parts.contains(kind) ? kind : kind.base,
  };
  final candidates = [...biggestFirst(staying), ...bigEnough];
  while (true) {
    // Again after each swap: a waiting part may now hold the last songs of its kind and take the
    // kind's place.
    for (final part in candidates) {
      if (placesWith({...shown, part}).length <= tuning.mostNeighbourhoods) shown.add(part);
    }
    final waiting = bigEnough.where((part) => !shown.contains(part)).firstOrNull;
    // Without a part of a kind that has no place, that kind would need one: nothing gets free.
    final places = placesWith(shown);
    final smallest = biggestFirst(shown.where((part) => places.contains(part.base))).lastOrNull;
    if (waiting == null ||
        smallest == null ||
        songsOf(waiting) < songsOf(smallest) * tuning.partSwapTimes) {
      return _inOrder(shown);
    }
    shown
      ..remove(smallest)
      ..add(waiting);
  }
}

List<MapKind> _inOrder(Iterable<MapKind> parts) =>
    parts.toList()..sort((a, b) => a.index.compareTo(b.index));
