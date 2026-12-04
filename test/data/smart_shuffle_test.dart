import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/logic/smart_shuffle.dart';
import 'package:music_player/data/logic/song_grouping.dart';

void main() {
  // 12 songs: artist A has 6 (two albums), B has 4, C has 2.
  final grouping = <int, SongGrouping>{
    for (var id = 0; id < 3; id++) id: const SongGrouping(artist: 'A', album: 'A1'),
    for (var id = 3; id < 6; id++) id: const SongGrouping(artist: 'A', album: 'A2'),
    for (var id = 6; id < 10; id++) id: const SongGrouping(artist: 'B', album: 'B1'),
    for (var id = 10; id < 12; id++) id: const SongGrouping(artist: 'C', album: 'C1'),
  };
  final songIds = List<int>.generate(12, (i) => i);

  int sameArtistNeighbours(List<int> order) {
    var count = 0;
    for (var i = 1; i < order.length; i++) {
      if (grouping[order[i]]!.artist == grouping[order[i - 1]]!.artist) count++;
    }
    return count;
  }

  test('keeps exactly the given songs', () {
    final result = smartShuffle(songIds, grouping, Random(1));
    expect(result..sort(), songIds);
  });

  test('duplicates in the list stay duplicates', () {
    final result = smartShuffle([1, 1, 7], grouping, Random(1));
    expect(result..sort(), [1, 1, 7]);
  });

  test('spreads artists better than a plain shuffle', () {
    var smartTotal = 0;
    var plainTotal = 0;
    for (var seed = 0; seed < 50; seed++) {
      smartTotal += sameArtistNeighbours(
          smartShuffle(songIds, grouping, Random(seed)));
      plainTotal +=
          sameArtistNeighbours([...songIds]..shuffle(Random(seed)));
    }
    expect(smartTotal, lessThan(plainTotal ~/ 2),
        reason: 'smart $smartTotal vs plain $plainTotal');
  });

  test('one artist\'s albums take turns', () {
    final result = smartShuffle(songIds, grouping, Random(3));
    final albumsOfA = [
      for (final id in result)
        if (grouping[id]!.artist == 'A') grouping[id]!.album,
    ];
    for (var i = 1; i < albumsOfA.length; i++) {
      expect(albumsOfA[i], isNot(albumsOfA[i - 1]), reason: '$albumsOfA');
    }
  });

  test('same seed, same order', () {
    expect(smartShuffle(songIds, grouping, Random(9)),
        smartShuffle(songIds, grouping, Random(9)));
  });
}
