import 'package:flutter/foundation.dart';

import '../config/tuning.dart';
import '../logic/song_facts.dart';
import 'map_kind.dart';
import 'map_kind_rules.dart';
import 'map_parts.dart';

/// Which songs live where on the music map. Every present song is in exactly one of three places:
/// a neighbourhood, [notYetSongIds] or [mixSongIds].
@immutable
class MusicMap {
  const MusicMap({
    required this.songIdsByKind,
    required this.notYetSongIds,
    required this.mixSongIds,
  });

  /// Only kinds and parts with songs, in the order of [MapKind]; most played song first.
  final Map<MapKind, List<int>> songIdsByKind;

  /// Songs that are not analysed (yet), by id.
  final List<int> notYetSongIds;

  /// Long mixes, analysed or not, by id. They have no place on the map.
  final List<int> mixSongIds;

  int get onMapCount => songIdsByKind.values.fold(0, (sum, songIds) => sum + songIds.length);

  /// The "636" of "208 of 636 songs are on the map so far": every song but the long mixes.
  int get mappableCount => onMapCount + notYetSongIds.length;

  List<int> songIdsOf(MapKind kind) => songIdsByKind[kind] ?? const [];

  @override
  bool operator ==(Object other) =>
      other is MusicMap &&
      songIdsByKind.length == other.songIdsByKind.length &&
      songIdsByKind.entries.every((e) => listEquals(e.value, other.songIdsByKind[e.key])) &&
      listEquals(notYetSongIds, other.notYetSongIds) &&
      listEquals(mixSongIds, other.mixSongIds);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered([
      for (final MapEntry(key: kind, value: songIds) in songIdsByKind.entries)
        Object.hash(kind, Object.hashAll(songIds)),
    ]),
    Object.hashAll(notYetSongIds),
    Object.hashAll(mixSongIds),
  );
}

/// Builds the map of the present songs [songIds]. [facts] and [longMixIds] may be from a moment
/// earlier or later: a song they know but [songIds] does not is left out, so the three counts always
/// add up. For an analysed song its facts say whether it is a mix.
///
/// A song of one of the [shownParts] is there, every other song is in its kind.
MusicMap buildMusicMap({
  required Iterable<int> songIds,
  required Map<int, SongFacts> facts,
  required Set<int> longMixIds,
  required Map<int, int> playCounts,
  required MusicMapTuning tuning,
  Iterable<MapKind> shownParts = const [],
}) {
  final shown = shownParts.toSet();
  final byKind = {
    for (final kind in MapKind.values)
      if (!kind.isPart || shown.contains(kind)) kind: <int>[],
  };
  final notYet = <int>[];
  final mixes = <int>[];
  for (final id in songIds) {
    final song = facts[id];
    if (song?.isMix ?? longMixIds.contains(id)) {
      mixes.add(id);
    } else if (song == null) {
      notYet.add(id);
    } else {
      final kind = mapKindOf(song, tuning);
      final part = mapPartOf(kind, mapStyleOf(song));
      (byKind[part] ?? byKind[kind]!).add(id);
    }
  }
  return MusicMap(
    songIdsByKind: {
      for (final MapEntry(key: kind, value: ids) in byKind.entries)
        if (ids.isNotEmpty) kind: _mostPlayedFirst(ids, playCounts),
    },
    notYetSongIds: notYet..sort(),
    mixSongIds: mixes..sort(),
  );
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
