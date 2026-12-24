import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/more_like_this.dart';
import 'package:music_player/data/logic/similarity.dart';

void main() {
  const noRandomness = MoreLikeThisTuning(randomness: 0);

  // Points on a half circle: song n sits at angle n × 10°, so similarity
  // falls off smoothly with the id distance.
  EmbeddingMatrix arc(int count) => EmbeddingMatrix.fromEmbeddings({
        for (var id = 0; id < count; id++)
          id: Float32List.fromList(
              [cos(id * pi / 18), sin(id * pi / 18)]),
      });

  Map<int, SongGrouping> everyoneDifferent(int count) => {
        for (var id = 0; id < count; id++)
          id: SongGrouping(artist: 'artist $id', album: 'album $id'),
      };

  List<int> queue(EmbeddingMatrix matrix,
      {required int seed,
      int length = 4,
      Map<int, SongGrouping>? grouping,
      Set<int> recent = const {},
      Set<int> excluded = const {},
      MoreLikeThisTuning tuning = noRandomness,
      int randomSeed = 0}) {
    return buildMoreLikeThisQueue(
      matrix: matrix,
      seedSongId: seed,
      length: length,
      groupingBySongId: grouping ?? everyoneDifferent(matrix.songCount),
      recentlyPlayedSongIds: recent,
      excludedSongIds: excluded,
      tuning: tuning,
      random: Random(randomSeed),
    );
  }

  test('blend picks songs near both the seed and the last song', () {
    // From 0 the nearest neighbour is 1, then 2 beats -1-style jumps.
    expect(queue(arc(10), seed: 0), [1, 2, 3, 4]);
  });

  test('seed weight 1 keeps every pick close to the seed (anchor)', () {
    final matrix = EmbeddingMatrix.fromEmbeddings({
      0: Float32List.fromList([1, 0]),
      1: Float32List.fromList([cos(0.3), sin(0.3)]),
      2: Float32List.fromList([cos(0.6), sin(0.6)]),
      3: Float32List.fromList([cos(-0.35), sin(-0.35)]),
    });
    const anchor =
        MoreLikeThisTuning(seedWeight: 1, lastSongWeight: 0, randomness: 0);
    const chain =
        MoreLikeThisTuning(seedWeight: 0, lastSongWeight: 1, randomness: 0);
    expect(queue(matrix, seed: 0, length: 3, tuning: anchor), [1, 3, 2]);
    expect(queue(matrix, seed: 0, length: 3, tuning: chain), [1, 2, 3]);
  });

  test('recently played songs are skipped', () {
    expect(queue(arc(10), seed: 0, recent: {1, 3}), [2, 4, 5, 6]);
  });

  test('songs played last come when no others are left, the longest ago first', () {
    // Song 9 has no sound data any more.
    const lastPlayedFirst = {2, 9, 0, 1, 3};
    expect(queue(arc(5), seed: 0, recent: lastPlayedFirst), [4, 3, 1, 2]);
    expect(queue(arc(5), seed: 0, length: 2, recent: lastPlayedFirst), [4, 3]);
    expect(queue(arc(4), seed: 0, recent: lastPlayedFirst), [3, 1, 2]);
  });

  test('excluded songs never come, also not when they were played last', () {
    expect(queue(arc(5), seed: 0, recent: {2, 1}, excluded: {2, 3}), [4, 1]);
  });

  test('never the same artist or album twice in a row', () {
    final grouping = {
      ...everyoneDifferent(10),
      1: const SongGrouping(artist: 'Same', album: 'X'),
      2: const SongGrouping(artist: 'Same', album: 'Y'),
      3: const SongGrouping(artist: 'Other', album: 'X'),
    };
    final result = queue(arc(10), seed: 0, grouping: grouping);
    for (var i = 1; i < result.length; i++) {
      expect(
          grouping[result[i]]!.sharesArtistOrAlbumWith(grouping[result[i - 1]]!),
          isFalse,
          reason: '$result');
    }
    expect(result.first, 1);
  });

  test('when only same-artist songs are left they still play', () {
    final grouping = {
      for (var id = 0; id < 4; id++)
        id: const SongGrouping(artist: 'Only', album: ''),
    };
    expect(queue(arc(4), seed: 0, length: 5, grouping: grouping), [1, 2, 3]);
  });

  test('randomness is seeded: same seed same queue, may differ otherwise',
      () {
    const random = MoreLikeThisTuning(randomness: 0.5);
    final matrix = arc(18);
    final a = queue(matrix, seed: 0, length: 8, tuning: random, randomSeed: 1);
    final b = queue(matrix, seed: 0, length: 8, tuning: random, randomSeed: 1);
    final c = queue(matrix, seed: 0, length: 8, tuning: random, randomSeed: 2);
    expect(a, b);
    expect(a, isNot(c));
    expect(a.toSet(), hasLength(8));
    expect(a, isNot(contains(0)));
  });
}
