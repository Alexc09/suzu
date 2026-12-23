import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/logic/shuffle_orders.dart';
import 'package:music_player/data/logic/similarity.dart';

import 'test_kit.dart';

/// Made-up songs 1–15 in 3 clusters (song id % 3 is its cluster), alike but no twins.
EmbeddingMatrix _clusters({Set<int> untagged = const {}}) {
  final random = Random(4);
  return EmbeddingMatrix.fromEmbeddings({
    for (var id = 1; id <= 15; id++)
      if (!untagged.contains(id)) id: axisEmbedding(id % 3, random, dimensions: 40, noise: 0.3),
  });
}

/// 200 made-up songs: 8 groups, and every tenth song is unlike all the others.
EmbeddingMatrix _groupsWithOddSongs() {
  final random = Random(11);
  return EmbeddingMatrix.fromEmbeddings({
    for (var id = 1; id <= 200; id++)
      id: axisEmbedding(id % 10 == 0 ? 8 + id ~/ 10 : id % 8, random, dimensions: 40, noise: 0.15),
  });
}

/// Mean similarity between neighbours in the last [share] of [order].
double _tailSimilarity(EmbeddingMatrix matrix, List<int> order, double share) {
  final first = (order.length * (1 - share)).round();
  var sum = 0.0;
  for (var i = first; i < order.length; i++) {
    sum += matrix.similarity(order[i - 1], order[i]);
  }
  return sum / (order.length - first);
}

int _clusterChanges(List<int> songIds) {
  var changes = 0;
  for (var i = 1; i < songIds.length; i++) {
    if (songIds[i] % 3 != songIds[i - 1] % 3) changes++;
  }
  return changes;
}

void main() {
  final songIds = [for (var id = 1; id <= 15; id++) id];

  group('randomOrder', () {
    test('uses every song once and repeats for the same seed', () {
      final order = randomOrder(songIds, Random(3));
      expect(order, unorderedEquals(songIds));
      expect(order, hasLength(songIds.length));
      expect(randomOrder(songIds, Random(3)), order);
      expect(randomOrder(songIds, Random(5)), isNot(order));
      expect(order, isNot(songIds), reason: 'seed 3 must reorder them');
    });
  });

  group('similarityOrder', () {
    test('nearest neighbour first: each cluster plays in one run', () {
      final order = similarityOrder(
        matrix: _clusters(),
        songIds: songIds,
        pickFromTop: 1,
        fitInPercent: 30,
        twinSimilarity: 0.97,
        random: Random(1),
      );
      expect(order, unorderedEquals(songIds));
      expect(_clusterChanges(order), 2);
    });

    test('without a start song, the first song is random', () {
      final firsts = {
        for (var seed = 0; seed < 20; seed++)
          similarityOrder(
            matrix: _clusters(),
            songIds: songIds,
            pickFromTop: 1,
            fitInPercent: 30,
            twinSimilarity: 0.97,
            random: Random(seed),
          ).first,
      };
      expect(firsts.length, greaterThan(3));
    });

    // A plain random order of these 15 songs changes cluster about 10 times out of 14.
    test('picking among the top 3 still keeps clusters mostly together', () {
      for (var seed = 0; seed < 5; seed++) {
        final order = similarityOrder(
          matrix: _clusters(),
          songIds: songIds,
          pickFromTop: 3,
          fitInPercent: 30,
          twinSimilarity: 0.97,
          random: Random(seed),
        );
        expect(order, unorderedEquals(songIds));
        expect(_clusterChanges(order), lessThanOrEqualTo(6), reason: 'seed $seed');
      }
      final orders = {
        for (var seed = 0; seed < 5; seed++)
          similarityOrder(
            matrix: _clusters(),
            songIds: songIds,
            pickFromTop: 3,
            fitInPercent: 30,
            twinSimilarity: 0.97,
            random: Random(seed),
          ).join(','),
      };
      expect(orders.length, greaterThan(1), reason: 'the randomness changes the order');
    });

    test('a start song in the list plays first', () {
      final order = similarityOrder(
        matrix: _clusters(),
        songIds: songIds,
        pickFromTop: 1,
        fitInPercent: 30,
        twinSimilarity: 0.97,
        random: Random(1),
        startSongId: 8,
      );
      expect(order.first, 8);
      expect(order.sublist(0, 5).map((id) => id % 3), everyElement(8 % 3));
    });

    test('an order that follows a song (the one playing) starts with a similar one', () {
      final order = similarityOrder(
        matrix: _clusters(),
        songIds: [
          for (final id in songIds)
            if (id != 8) id,
        ],
        pickFromTop: 1,
        fitInPercent: 30,
        twinSimilarity: 0.97,
        random: Random(1),
        followsSongIds: [8],
      );
      expect(order.sublist(0, 4).map((id) => id % 3), everyElement(8 % 3));
    });

    test('songs without AI tags go at the end in random order', () {
      final untagged = {2, 9, 13};
      final orders = [
        for (final seed in [1, 2, 3])
          similarityOrder(
            matrix: _clusters(untagged: untagged),
            songIds: songIds,
            pickFromTop: 1,
            fitInPercent: 30,
            twinSimilarity: 0.97,
            random: Random(seed),
          ),
      ];
      for (final order in orders) {
        expect(order, unorderedEquals(songIds));
        expect(order.sublist(12).toSet(), untagged);
      }
      expect(
        orders.map((o) => o.sublist(12).join(',')).toSet().length,
        greaterThan(1),
        reason: 'their order is random',
      );
    });

    group('without AI tags', () {
      const tagged = [1, 2, 4];
      List<int> orderOf(List<int> list, int seed, {int? followsSongId}) => similarityOrder(
        matrix: _clusters(),
        songIds: list,
        pickFromTop: 3,
        fitInPercent: 30,
        twinSimilarity: 0.97,
        random: Random(seed),
        followsSongIds: [?followsSongId],
      );
      int copiesSideBySide(List<int> order) => [
        for (var i = 1; i < order.length; i++)
          if (order[i] == order[i - 1]) i,
      ].length;

      test('a song listed twice is kept apart, in an order that stays random', () {
        const list = [...tagged, 500, 500, 501, 502, 503];
        final firsts = <int>{};
        for (var seed = 0; seed < 300; seed++) {
          final order = orderOf(list, seed);
          expect(order, unorderedEquals(list));
          expect(order.take(tagged.length), unorderedEquals(tagged));
          expect(copiesSideBySide(order), 0, reason: 'seed $seed: $order');
          expect(orderOf(list, seed), order);
          firsts.add(order[tagged.length]);
        }
        expect(firsts, {500, 501, 502, 503});
      });

      test('a copy of the song that plays does not come next', () {
        const list = [500, 500, 501, 502, 503];
        for (var seed = 0; seed < 300; seed++) {
          final order = orderOf(list, seed, followsSongId: 500);
          expect(order, unorderedEquals(list));
          expect(copiesSideBySide([500, ...order]), 0, reason: 'seed $seed: $order');
        }
      });

      test('copies are side by side only as often as they have to be', () {
        for (final (list, follows, least) in [
          (const [500, 500, 501], null, 0),
          (const [500, 501, 501], 500, 0),
          (const [500, 500, 501], 500, 1),
          (const [500, 500, 500, 501, 501], null, 0),
          (const [500, 500, 500, 500, 501], null, 2),
          (const [500, 500, 500], 500, 3),
        ]) {
          for (var seed = 0; seed < 50; seed++) {
            final order = orderOf(list, seed, followsSongId: follows);
            expect(order, unorderedEquals(list));
            expect(copiesSideBySide([?follows, ...order]), least, reason: '$list $follows $order');
          }
        }
      });
    });

    test('with no AI tags at all, every song is in random order', () {
      final order = similarityOrder(
        matrix: EmbeddingMatrix.fromEmbeddings(const <int, Float32List>{}),
        songIds: songIds,
        pickFromTop: 3,
        fitInPercent: 30,
        twinSimilarity: 0.97,
        random: Random(2),
      );
      expect(order, unorderedEquals(songIds));
    });

    test('a song listed twice is placed twice', () {
      final order = similarityOrder(
        matrix: _clusters(),
        songIds: [1, 4, 1, 7],
        pickFromTop: 1,
        fitInPercent: 30,
        twinSimilarity: 0.97,
        random: Random(1),
      );
      expect(order, unorderedEquals([1, 4, 1, 7]));
    });

    group('twins', () {
      /// [_groupsWithOddSongs] with, as song 1000 and up, second files of [copies].
      EmbeddingMatrix withCopiesOf(List<int> copies) {
        final songs = _groupsWithOddSongs();
        return EmbeddingMatrix.fromEmbeddings({
          for (final id in songs.songIds) id: songs.row(songs.rowOf(id)),
          for (final (i, id) in copies.indexed) 1000 + i: songs.row(songs.rowOf(id)),
        });
      }

      int twinsSideBySide(EmbeddingMatrix matrix, List<int> order) {
        var count = 0;
        for (var i = 1; i < order.length; i++) {
          if (matrix.similarity(order[i - 1], order[i]) >= 0.97) count++;
        }
        return count;
      }

      List<int> orderOf(
        EmbeddingMatrix matrix,
        List<int> list,
        int seed, {
        int fitInPercent = 30,
        double twinSimilarity = 0.97,
        int? startSongId,
        int? followsSongId,
      }) => similarityOrder(
        matrix: matrix,
        songIds: list,
        pickFromTop: 3,
        fitInPercent: fitInPercent,
        twinSimilarity: twinSimilarity,
        random: Random(seed),
        startSongId: startSongId,
        followsSongIds: [?followsSongId],
      );

      test('a song listed twice and two files of one recording are kept apart', () {
        final matrix = withCopiesOf([7]);
        for (final twin in [7, 1000]) {
          for (final count in [8, 20, 200]) {
            for (final fitInPercent in [0, 30, 100]) {
              for (var seed = 0; seed < 20; seed++) {
                final list = [for (var id = 1; id <= count; id++) id, twin];
                final order = orderOf(matrix, list, seed, fitInPercent: fitInPercent);
                expect(order, unorderedEquals(list));
                expect(
                  twinsSideBySide(matrix, order),
                  0,
                  reason: 'twin $twin, $count songs, $fitInPercent %, seed $seed',
                );
              }
            }
          }
        }
      });

      test('more twins than are compared exactly are kept apart too', () {
        final matrix = withCopiesOf(List.filled(60, 7));
        for (var seed = 0; seed < 5; seed++) {
          final order = orderOf(matrix, matrix.songIds, seed);
          expect(order, unorderedEquals(matrix.songIds));
          expect(twinsSideBySide(matrix, order), 0, reason: 'seed $seed');
        }
      });

      test('a copy of the song the order follows does not come next', () {
        final matrix = withCopiesOf([7]);
        final list = [for (var id = 1; id <= 20; id++) id];
        for (var seed = 0; seed < 20; seed++) {
          for (final playing in [7, 1000]) {
            final order = orderOf(matrix, list, seed, followsSongId: playing);
            expect(order, unorderedEquals(list));
            expect(order.first, isNot(7), reason: 'song $playing plays, seed $seed');
          }
          expect(orderOf(matrix, list, seed, startSongId: 7).first, 7);
        }
      });

      test('a copy of the playing song comes in the second half, not two songs later', () {
        final matrix = withCopiesOf([7]);
        for (final count in [8, 20, 200]) {
          final list = [for (var id = 1; id <= count; id++) id];
          for (var seed = 0; seed < 20; seed++) {
            // Another file of the recording, and the same song listed twice.
            for (final playing in [1000, 7]) {
              final order = orderOf(matrix, list, seed, followsSongId: playing);
              expect(order, unorderedEquals(list));
              final reason = 'song $playing plays, $count songs, seed $seed';
              expect(order.indexOf(7) + 1, greaterThanOrEqualTo(count / 2), reason: reason);
            }
          }
        }
      });

      test('copies are at least a quarter of a long list apart', () {
        final matrix = withCopiesOf([7, 30, 81]);
        for (final fitInPercent in [0, 30, 100]) {
          for (var seed = 0; seed < 20; seed++) {
            final order = orderOf(matrix, matrix.songIds, seed, fitInPercent: fitInPercent);
            expect(order, unorderedEquals(matrix.songIds));
            for (final (song, copy) in [(7, 1000), (30, 1001), (81, 1002)]) {
              expect(
                (order.indexOf(song) - order.indexOf(copy)).abs(),
                greaterThan(200 ~/ 4),
                reason: 'song $song, $fitInPercent %, seed $seed',
              );
            }
          }
        }
      });

      test('they play in a row only when there is no other place', () {
        final matrix = _groupsWithOddSongs();
        for (var seed = 0; seed < 10; seed++) {
          expect(orderOf(matrix, [1, 1, 2], seed), [1, 2, 1]);
          expect(orderOf(matrix, [1, 1, 2], seed, startSongId: 2), [2, 1, 1]);
          expect(orderOf(matrix, [1, 1, 1], seed), [1, 1, 1]);
        }
      });

      test('songs that are only alike are ordered as without the rule', () {
        final matrix = _groupsWithOddSongs();
        var closest = 0.0;
        for (var a = 1; a <= 200; a++) {
          for (var b = a + 1; b <= 200; b++) {
            closest = max(closest, matrix.similarity(a, b));
          }
        }
        for (var seed = 0; seed < 5; seed++) {
          expect(
            orderOf(matrix, matrix.songIds, seed, twinSimilarity: closest + 0.001),
            orderOf(matrix, matrix.songIds, seed, twinSimilarity: 2),
          );
        }
      });
    });

    test('fitting in the songs left over makes the end smoother', () {
      final matrix = _groupsWithOddSongs();
      for (var seed = 0; seed < 10; seed++) {
        List<int> order(int fitInPercent) => similarityOrder(
          matrix: matrix,
          songIds: matrix.songIds,
          pickFromTop: 3,
          fitInPercent: fitInPercent,
          twinSimilarity: 0.97,
          random: Random(seed),
          startSongId: 5,
        );
        final leftOver = order(0);
        final fittedIn = order(30);
        expect(fittedIn, unorderedEquals(matrix.songIds));
        expect(fittedIn.first, 5);
        expect(order(30), fittedIn, reason: 'the same seed gives the same order');
        for (final share in [0.1, 0.2]) {
          expect(
            _tailSimilarity(matrix, fittedIn, share),
            greaterThan(_tailSimilarity(matrix, leftOver, share) + 0.1),
            reason: 'seed $seed, last $share',
          );
        }
        expect(
          _tailSimilarity(matrix, fittedIn, 1 - 1 / 200),
          greaterThan(_tailSimilarity(matrix, leftOver, 1 - 1 / 200)),
          reason: 'seed $seed, the whole order',
        );
      }
    });

    test('different seeds give clearly different orders', () {
      final matrix = _groupsWithOddSongs();
      Set<String> steps(int seed) {
        final order = similarityOrder(
          matrix: matrix,
          songIds: matrix.songIds,
          pickFromTop: 3,
          fitInPercent: 30,
          twinSimilarity: 0.97,
          random: Random(seed),
          startSongId: 5,
        );
        return {for (var i = 1; i < order.length; i++) '${order[i - 1]} ${order[i]}'};
      }

      for (var seed = 0; seed < 5; seed++) {
        expect(steps(seed).intersection(steps(seed + 1)).length, lessThan(199 ~/ 2));
      }
    });

    test('every list size, start and share uses each entry once', () {
      final matrix = _clusters(untagged: {2, 9});
      for (var count = 0; count <= songIds.length; count++) {
        for (final fitInPercent in [0, 30, 100]) {
          for (final start in [null, 1, 2, 15, 99]) {
            final list = [...songIds.take(count), if (count > 2) 1];
            final order = similarityOrder(
              matrix: matrix,
              songIds: list,
              pickFromTop: 3,
              fitInPercent: fitInPercent,
              twinSimilarity: 0.97,
              random: Random(count),
              startSongId: start,
            );
            expect(order, unorderedEquals(list));
            if (start == 1 && count > 0) expect(order.first, 1);
          }
        }
      }
    });

    test('a share outside 0 to 100 is refused', () {
      for (final fitInPercent in [-1, 101]) {
        expect(
          () => similarityOrder(
            matrix: _clusters(),
            songIds: songIds,
            pickFromTop: 3,
            fitInPercent: fitInPercent,
            twinSimilarity: 0.97,
            random: Random(1),
          ),
          throwsArgumentError,
        );
      }
    });

    test('an order can not both start with a song and follow one', () {
      expect(
        () => similarityOrder(
          matrix: _clusters(),
          songIds: songIds,
          pickFromTop: 3,
          fitInPercent: 30,
          twinSimilarity: 0.97,
          random: Random(1),
          startSongId: 1,
          followsSongIds: [2],
        ),
        throwsArgumentError,
      );
    });

    test('pickFromTop below 1 is refused', () {
      expect(
        () => similarityOrder(
          matrix: _clusters(),
          songIds: songIds,
          pickFromTop: 0,
          fitInPercent: 30,
          twinSimilarity: 0.97,
          random: Random(1),
        ),
        throwsArgumentError,
      );
    });

    test('the background version gives the same order for the same seed', () async {
      final matrix = _clusters();
      final inBackground = await similarityOrderInBackground(
        matrix: matrix,
        songIds: songIds,
        pickFromTop: 3,
        fitInPercent: 30,
        twinSimilarity: 0.97,
        randomSeed: 6,
      );
      expect(
        inBackground,
        similarityOrder(
          matrix: matrix,
          songIds: songIds,
          pickFromTop: 3,
          fitInPercent: 30,
          twinSimilarity: 0.97,
          random: Random(6),
        ),
      );
    });
  });
}
