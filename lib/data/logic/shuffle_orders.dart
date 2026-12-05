import 'dart:isolate';
import 'dart:math';

import 'similarity.dart';

/// "Shuffle": [songIds] in plain random order, each entry once. Songs by one artist are not kept
/// apart (user decision, 2026-12-04).
List<int> randomOrder(List<int> songIds, Random random) =>
    [...songIds]..shuffle(random);

/// "Shuffle by similarity": [songIds] ordered so each next song is similar to the one before.
///
/// The order starts from [startSongId]: when it is in [songIds] and has AI tags it plays first;
/// when it is not in the list but has tags (the song playing now), the first pick is similar to
/// it. Otherwise a random song of the list with tags starts. Each next song is picked at random
/// among the [pickFromTop] remaining songs most similar to the last one. Songs without AI tags
/// go at the end, in random order. Each entry of [songIds] is used once.
List<int> similarityOrder({
  required EmbeddingMatrix matrix,
  required List<int> songIds,
  required int pickFromTop,
  required Random random,
  int? startSongId,
}) {
  if (pickFromTop < 1) {
    throw ArgumentError.value(pickFromTop, 'pickFromTop', 'must be at least 1');
  }
  // Positions in songIds, so a song listed twice is placed twice.
  final remaining = <int>[];
  final untagged = <int>[];
  for (var position = 0; position < songIds.length; position++) {
    (matrix.contains(songIds[position]) ? remaining : untagged).add(position);
  }
  final order = <int>[];
  int? lastRow;

  void take(int remainingIndex) {
    final position = remaining.removeAt(remainingIndex);
    order.add(position);
    lastRow = matrix.rowOf(songIds[position]);
  }

  if (startSongId != null) {
    final startIndex = remaining.indexWhere((p) => songIds[p] == startSongId);
    if (startIndex >= 0) {
      take(startIndex);
    } else if (matrix.contains(startSongId)) {
      lastRow = matrix.rowOf(startSongId);
    }
  }
  if (lastRow == null && remaining.isNotEmpty) {
    take(random.nextInt(remaining.length));
  }

  while (remaining.isNotEmpty) {
    final from = lastRow!;
    final ranked =
        [
          for (var i = 0; i < remaining.length; i++)
            (
              index: i,
              score: matrix.dotRows(from, matrix.rowOf(songIds[remaining[i]])),
            ),
        ]..sort((a, b) {
          final byScore = b.score.compareTo(a.score);
          // Ties go to the earlier song of the list, so a seed always gives one order.
          return byScore != 0 ? byScore : a.index.compareTo(b.index);
        });
    take(ranked[random.nextInt(min(pickFromTop, ranked.length))].index);
  }
  untagged.shuffle(random);
  return [
    for (final position in [...order, ...untagged]) songIds[position],
  ];
}

/// [similarityOrder] in a background isolate: it compares every song with every other one,
/// which takes far longer than a frame for a whole library.
Future<List<int>> similarityOrderInBackground({
  required EmbeddingMatrix matrix,
  required List<int> songIds,
  required int pickFromTop,
  required int randomSeed,
  int? startSongId,
}) => Isolate.run(
  () => similarityOrder(
    matrix: matrix,
    songIds: songIds,
    pickFromTop: pickFromTop,
    random: Random(randomSeed),
    startSongId: startSongId,
  ),
);
