import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/logic/shuffle_orders.dart';
import 'package:music_player/data/logic/similarity.dart';

import 'test_kit.dart';

/// Made-up songs 1–15 in 3 clusters (song id % 3 is its cluster).
EmbeddingMatrix _clusters({Set<int> untagged = const {}}) {
  final random = Random(4);
  return EmbeddingMatrix.fromEmbeddings({
    for (var id = 1; id <= 15; id++)
      if (!untagged.contains(id)) id: axisEmbedding(id % 3, random),
  });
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
          random: Random(seed),
        );
        expect(order, unorderedEquals(songIds));
        expect(
          _clusterChanges(order),
          lessThanOrEqualTo(6),
          reason: 'seed $seed',
        );
      }
      final orders = {
        for (var seed = 0; seed < 5; seed++)
          similarityOrder(
            matrix: _clusters(),
            songIds: songIds,
            pickFromTop: 3,
            random: Random(seed),
          ).join(','),
      };
      expect(
        orders.length,
        greaterThan(1),
        reason: 'the randomness changes the order',
      );
    });

    test('a start song in the list plays first', () {
      final order = similarityOrder(
        matrix: _clusters(),
        songIds: songIds,
        pickFromTop: 1,
        random: Random(1),
        startSongId: 8,
      );
      expect(order.first, 8);
      expect(order.sublist(0, 5).map((id) => id % 3), everyElement(8 % 3));
    });

    test(
      'a start song outside the list (the one playing) picks a similar first song',
      () {
        final order = similarityOrder(
          matrix: _clusters(),
          songIds: [
            for (final id in songIds)
              if (id != 8) id,
          ],
          pickFromTop: 1,
          random: Random(1),
          startSongId: 8,
        );
        expect(order.sublist(0, 4).map((id) => id % 3), everyElement(8 % 3));
      },
    );

    test('songs without AI tags go at the end in random order', () {
      final untagged = {2, 9, 13};
      final orders = [
        for (final seed in [1, 2, 3])
          similarityOrder(
            matrix: _clusters(untagged: untagged),
            songIds: songIds,
            pickFromTop: 1,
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

    test('with no AI tags at all, every song is in random order', () {
      final order = similarityOrder(
        matrix: EmbeddingMatrix.fromEmbeddings(const <int, Float32List>{}),
        songIds: songIds,
        pickFromTop: 3,
        random: Random(2),
      );
      expect(order, unorderedEquals(songIds));
    });

    test('a song listed twice is placed twice', () {
      final order = similarityOrder(
        matrix: _clusters(),
        songIds: [1, 4, 1, 7],
        pickFromTop: 1,
        random: Random(1),
      );
      expect(order, unorderedEquals([1, 4, 1, 7]));
    });

    test('pickFromTop below 1 is refused', () {
      expect(
        () => similarityOrder(
          matrix: _clusters(),
          songIds: songIds,
          pickFromTop: 0,
          random: Random(1),
        ),
        throwsArgumentError,
      );
    });

    test(
      'the background version gives the same order for the same seed',
      () async {
        final matrix = _clusters();
        final inBackground = await similarityOrderInBackground(
          matrix: matrix,
          songIds: songIds,
          pickFromTop: 3,
          randomSeed: 6,
        );
        expect(
          inBackground,
          similarityOrder(
            matrix: matrix,
            songIds: songIds,
            pickFromTop: 3,
            random: Random(6),
          ),
        );
      },
    );
  });
}
