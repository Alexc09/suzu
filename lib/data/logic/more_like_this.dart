import 'dart:isolate';
import 'dart:math';

import '../config/tuning.dart';
import 'similarity.dart';
import 'song_grouping.dart';

export 'song_grouping.dart';

/// Builds a "Play more like this" queue after [seedSongId] (the seed itself
/// is not in the result).
///
/// Each next song has the best score = seedWeight × similarity to the seed +
/// lastSongWeight × similarity to the last song in the queue + a random
/// amount up to `randomness`. The next song never shares the artist or album
/// of the last one, unless no other song is left. Songs in [excludedSongIds]
/// never come.
///
/// Songs in [recentlyPlayedSongIds], the last played first, come only when all
/// others are in the queue: the longest ago first.
List<int> buildMoreLikeThisQueue({
  required EmbeddingMatrix matrix,
  required int seedSongId,
  required int length,
  required Map<int, SongGrouping> groupingBySongId,
  required Iterable<int> recentlyPlayedSongIds,
  Set<int> excludedSongIds = const {},
  required MoreLikeThisTuning tuning,
  required Random random,
}) {
  final seedScores = matrix.similaritiesToSong(seedSongId);
  final recentSongIds = [
    for (final id in recentlyPlayedSongIds)
      if (id != seedSongId && matrix.contains(id) && !excludedSongIds.contains(id)) id,
  ];
  final skippedSongIds = {seedSongId, ...recentSongIds, ...excludedSongIds};
  final remainingRows = <int>{
    for (var row = 0; row < matrix.songCount; row++)
      if (!skippedSongIds.contains(matrix.songIds[row])) row,
  };
  final queue = <int>[];
  var lastRow = matrix.rowOf(seedSongId);
  while (queue.length < length && remainingRows.isNotEmpty) {
    final lastScores = matrix.similaritiesTo(matrix.row(lastRow));
    final lastGrouping = groupingBySongId[matrix.songIds[lastRow]];
    int? bestRow;
    int? bestRowIgnoringGrouping;
    var bestScore = double.negativeInfinity;
    var bestScoreIgnoringGrouping = double.negativeInfinity;
    // Rows are visited in ascending order so equal scores always pick the
    // same song for the same random seed.
    for (final row in remainingRows.toList()..sort()) {
      final score = tuning.seedWeight * seedScores[row] +
          tuning.lastSongWeight * lastScores[row] +
          tuning.randomness * random.nextDouble();
      if (score > bestScoreIgnoringGrouping) {
        bestScoreIgnoringGrouping = score;
        bestRowIgnoringGrouping = row;
      }
      final grouping = groupingBySongId[matrix.songIds[row]];
      final repeatsGroup = lastGrouping != null &&
          grouping != null &&
          grouping.sharesArtistOrAlbumWith(lastGrouping);
      if (!repeatsGroup && score > bestScore) {
        bestScore = score;
        bestRow = row;
      }
    }
    final chosenRow = bestRow ?? bestRowIgnoringGrouping!;
    queue.add(matrix.songIds[chosenRow]);
    remainingRows.remove(chosenRow);
    lastRow = chosenRow;
  }
  return [...queue, ...recentSongIds.reversed.take(length - queue.length)];
}

/// [buildMoreLikeThisQueue] in a background isolate, with a seeded random
/// generator (pass a new seed each time for a fresh queue).
Future<List<int>> buildMoreLikeThisQueueInBackground({
  required EmbeddingMatrix matrix,
  required int seedSongId,
  required int length,
  required Map<int, SongGrouping> groupingBySongId,
  required List<int> recentlyPlayedSongIds,
  required Set<int> excludedSongIds,
  required MoreLikeThisTuning tuning,
  required int randomSeed,
}) =>
    Isolate.run(() => buildMoreLikeThisQueue(
          matrix: matrix,
          seedSongId: seedSongId,
          length: length,
          groupingBySongId: groupingBySongId,
          recentlyPlayedSongIds: recentlyPlayedSongIds,
          excludedSongIds: excludedSongIds,
          tuning: tuning,
          random: Random(randomSeed),
        ));
