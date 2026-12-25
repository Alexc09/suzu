import 'package:flutter/foundation.dart';

import '../database/enums.dart';
import '../logic/song_facts.dart';
import 'map_kind.dart';

/// Which songs live where on the music map. Every present song is in exactly one of four places:
/// a neighbourhood, [notYetSongIds], [failedSongIds] or [mixSongIds].
@immutable
class MusicMap {
  const MusicMap({
    required this.songIdsByKind,
    required this.notYetSongIds,
    this.failedSongIds = const [],
    required this.mixSongIds,
    this.newParts = const [],
  });

  /// Only neighbourhoods with songs, by tag; most played song first.
  final Map<MapKind, List<int>> songIdsByKind;

  /// Songs that are still to analyse, by id.
  final List<int> notYetSongIds;

  /// Songs that could not be analysed, by id.
  final List<int> failedSongIds;

  /// Long mixes, analysed or not, by id. They have no place on the map.
  final List<int> mixSongIds;

  /// The styles among the neighbourhoods that the user was not told of yet, the biggest first.
  final List<MapKind> newParts;

  int get onMapCount => songIdsByKind.values.fold(0, (sum, songIds) => sum + songIds.length);

  /// The "636" of "208 of 636 songs are on the map so far": every song but the
  /// long mixes and those that could not be analysed.
  int get mappableCount => onMapCount + notYetSongIds.length;

  /// A walk needs two neighbourhoods to go between.
  bool get hasPlacesToWalk => songIdsByKind.length > 1;

  List<int> songIdsOf(MapKind kind) => songIdsByKind[kind] ?? const [];

  /// Whether a style of the genre [kind] has a neighbourhood of its own.
  bool hasStylesOf(MapKind kind) =>
      songIdsByKind.keys.any((other) => other.isStyle && other.base == kind);

  @override
  bool operator ==(Object other) =>
      other is MusicMap &&
      songIdsByKind.length == other.songIdsByKind.length &&
      songIdsByKind.entries.every((e) => listEquals(e.value, other.songIdsByKind[e.key])) &&
      listEquals(notYetSongIds, other.notYetSongIds) &&
      listEquals(failedSongIds, other.failedSongIds) &&
      listEquals(mixSongIds, other.mixSongIds) &&
      listEquals(newParts, other.newParts);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered([
      for (final MapEntry(key: kind, value: songIds) in songIdsByKind.entries)
        Object.hash(kind, Object.hashAll(songIds)),
    ]),
    Object.hashAll(notYetSongIds),
    Object.hashAll(failedSongIds),
    Object.hashAll(mixSongIds),
    Object.hashAll(newParts),
  );
}

/// Builds the map of the present songs [songIds]. [facts] and [longMixIds] may be from a moment
/// earlier or later: a song they know but [songIds] does not is left out, so the four counts always
/// add up. For an analysed song its facts say whether it is a mix, and it did not fail, whatever
/// [failedSongIds] say.
///
/// Each song is in the neighbourhood of its best style when that is one of the [shownParts], else in
/// the one of its genre. Null [shownParts] are all styles. Of the [newParts] those with songs count.
MusicMap buildMusicMap({
  required Iterable<int> songIds,
  required Map<int, SongFacts> facts,
  required Set<int> longMixIds,
  Set<int> failedSongIds = const {},
  required Map<int, int> playCounts,
  required Iterable<MapKind>? shownParts,
  Iterable<MapKind> newParts = const [],
}) {
  final shown = shownParts?.toSet();
  final byKind = <MapKind, List<int>>{};
  final notYet = <int>[];
  final failed = <int>[];
  final mixes = <int>[];
  for (final id in songIds) {
    final song = facts[id];
    if (song?.isMix ?? longMixIds.contains(id)) {
      mixes.add(id);
    } else if (song == null) {
      (failedSongIds.contains(id) ? failed : notYet).add(id);
    } else {
      final style = MapKind.ofStyle(mapStyleOf(song));
      final kind = shown == null || shown.contains(style) ? style : style.base;
      (byKind[kind] ??= []).add(id);
    }
  }
  return MusicMap(
    songIdsByKind: {
      for (final kind in byKind.keys.toList()..sort())
        kind: _mostPlayedFirst(byKind[kind]!, playCounts),
    },
    notYetSongIds: notYet..sort(),
    failedSongIds: failed..sort(),
    mixSongIds: mixes..sort(),
    newParts: newParts.where(byKind.containsKey).toList(),
  );
}

/// The one style that places a song: the AI's best guess. After a style fix by the user it is that
/// guess only while the song still has it, else the first of the song's styles by name, because
/// they have no best-first order. Null when it has none.
String? mapStyleOf(SongFacts song) {
  final best = song.aiTopStyle;
  if (!song.fixedFields.contains(LabelField.style) || song.styles.contains(best)) return best;
  return song.styles.isEmpty ? null : song.styles.reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
}

/// Songs with the same number of plays go by a fixed hash: in id order the songs of one album would
/// stand together, and a library without plays would show one album.
List<int> _mostPlayedFirst(List<int> songIds, Map<int, int> playCounts) {
  final keyed =
      [for (final id in songIds) (id: id, plays: playCounts[id] ?? 0, tie: songIdHash(id))]
        ..sort((a, b) {
          final byPlays = b.plays.compareTo(a.plays);
          if (byPlays != 0) return byPlays;
          final byTie = a.tie.compareTo(b.tie);
          return byTie != 0 ? byTie : a.id.compareTo(b.id);
        });
  return [for (final song in keyed) song.id];
}

/// FNV-1a over the id's four bytes, lowest first, so that neighbouring ids end up far apart. Not
/// Dart's `hashCode`, which may differ between runs: the order must stay.
int songIdHash(int songId) {
  const fnvOffset = 2166136261;
  const fnvPrime = 16777619;
  const idBits = 32;
  const byteBits = 8;
  var hash = fnvOffset;
  for (var shift = 0; shift < idBits; shift += byteBits) {
    hash ^= (songId >> shift) & 0xFF;
    hash = (hash * fnvPrime) & 0xFFFFFFFF;
  }
  return hash;
}
