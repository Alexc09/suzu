import 'dart:math';

import 'song_grouping.dart';

/// Shuffles [songIds] so songs by one artist (or, without an artist, from
/// one album) are spread through the list instead of bunched, and an
/// artist's albums take turns. Only songs from [songIds] are used, each
/// as often as it appears there.
///
/// Method: each artist's songs get evenly spaced slots between 0 and 1,
/// starting at a random offset, with a little jitter; the list is then sorted
/// by slot.
List<int> smartShuffle(List<int> songIds,
    Map<int, SongGrouping> groupingBySongId, Random random) {
  final groups = <String, List<int>>{};
  for (var i = 0; i < songIds.length; i++) {
    final grouping = groupingBySongId[songIds[i]];
    (groups[_groupKey(grouping, i)] ??= []).add(i);
  }

  final slotted = <(double, int)>[];
  // Sorted keys so the result depends only on the seed, not map order.
  for (final key in groups.keys.toList()..sort()) {
    final positions =
        _albumsTakingTurns(groups[key]!, songIds, groupingBySongId, random);
    final spacing = 1 / positions.length;
    final offset = random.nextDouble() * spacing;
    for (var n = 0; n < positions.length; n++) {
      final jitter = (random.nextDouble() - 0.5) * spacing * _jitterShare;
      slotted.add((offset + n * spacing + jitter, positions[n]));
    }
  }
  slotted.sort((a, b) {
    final bySlot = a.$1.compareTo(b.$1);
    return bySlot != 0 ? bySlot : a.$2.compareTo(b.$2);
  });
  return [for (final (_, position) in slotted) songIds[position]];
}

/// Share of the spacing a slot may move, so neighbours of one artist rarely
/// swap but the pattern is not rigid.
const double _jitterShare = 0.4;

/// Songs with an artist group by artist, then by album; a song with
/// neither is its own group.
String _groupKey(SongGrouping? grouping, int position) {
  if (grouping != null && grouping.artist.isNotEmpty) {
    return 'artist:${grouping.artist}';
  }
  if (grouping != null && grouping.album.isNotEmpty) {
    return 'album:${grouping.album}';
  }
  return 'single:$position';
}

/// One artist's songs in an order where albums take turns.
List<int> _albumsTakingTurns(List<int> positions, List<int> songIds,
    Map<int, SongGrouping> groupingBySongId, Random random) {
  final byAlbum = <String, List<int>>{};
  for (final position in positions) {
    final album = groupingBySongId[songIds[position]]?.album ?? '';
    (byAlbum[album] ??= []).add(position);
  }
  final albums = byAlbum.keys.toList()
    ..sort()
    ..shuffle(random);
  for (final album in albums) {
    byAlbum[album]!.shuffle(random);
  }
  final ordered = <int>[];
  for (var round = 0; ordered.length < positions.length; round++) {
    for (final album in albums) {
      final songs = byAlbum[album]!;
      if (round < songs.length) ordered.add(songs[round]);
    }
  }
  return ordered;
}
