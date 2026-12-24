import '../config/tuning.dart';
import 'map_kind.dart';

/// Which styles have a neighbourhood of their own ("parts" of their genre), by tag. The share of the
/// songs on the map decides, however big the genre is, so that the rule fits a library of any size.
///
/// It is chosen once each time the map opens; [saved] is the choice of last time, so the town changes
/// little: a part that shows stays with fewer songs than it needed to appear.
///
/// [songCounts] are the songs on the map as if every style had its place. [notYetCount] are the songs
/// still to analyse.
/// A style that can't have a place ([MapKind.canBePart]) never gets one, also when it is [saved].
/// The same input in any order gives the same answer, and that answer as [saved] gives it again.
List<MapKind> chooseMapParts({
  required Map<MapKind, int> songCounts,
  required int notYetCount,
  required Iterable<MapKind> saved,
  required MusicMapTuning tuning,
}) {
  final onMap = songCounts.values.fold(0, (sum, songs) => sum + songs);
  final before = saved.where((kind) => kind.canBePart).toSet();
  if (!canChooseMapParts(onMapCount: onMap, notYetCount: notYetCount, tuning: tuning)) {
    return _inOrder(before);
  }

  int songsOf(MapKind part) => songCounts[part] ?? 0;
  // Equal ones by tag.
  List<MapKind> biggestFirst(Iterable<MapKind> parts) => parts.toList()
    ..sort((a, b) {
      final bySongs = songsOf(b).compareTo(songsOf(a));
      return bySongs != 0 ? bySongs : a.compareTo(b);
    });
  bool has(MapKind part, {required int songs, required double share}) =>
      songsOf(part) >= songs && songsOf(part) / onMap >= share;

  final staying = before.where(
    (part) => has(part, songs: tuning.partStaysFromSongs, share: tuning.partStaysFromShare),
  );
  final bigEnough = biggestFirst(
    songCounts.keys.where(
      (kind) =>
          kind.canBePart && has(kind, songs: tuning.partFromSongs, share: tuning.partFromShare),
    ),
  );

  final shown = <MapKind>{};
  // A genre whose songs are all in parts that show takes no place.
  Set<MapKind> placesWith(Set<MapKind> parts) => {
    for (final MapEntry(key: kind, value: songs) in songCounts.entries)
      if (songs > 0) parts.contains(kind) ? kind : kind.base,
  };
  final candidates = [...biggestFirst(staying), ...bigEnough];
  while (true) {
    // Again after each swap: a waiting part may now hold the last songs of its genre and take the
    // genre's place.
    for (final part in candidates) {
      if (placesWith({...shown, part}).length <= tuning.mostNeighbourhoods) shown.add(part);
    }
    final waiting = bigEnough.where((part) => !shown.contains(part)).firstOrNull;
    // Without a part of a genre that has no place, that genre would need one: nothing gets free.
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

/// Whether enough songs are analysed to choose the parts. Before that the first songs analysed would
/// decide the town for good, so it stays as it was saved.
bool canChooseMapParts({
  required int onMapCount,
  required int notYetCount,
  required MusicMapTuning tuning,
}) =>
    // Shares are divided, never multiplied: 7 of 100 is exactly 0.07, but 0.07 × 100 is more than 7.
    onMapCount > 0 && notYetCount / (onMapCount + notYetCount) <= tuning.splitMostNotYetShare;

List<MapKind> _inOrder(Iterable<MapKind> parts) => parts.toList()..sort();
