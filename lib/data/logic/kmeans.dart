import 'dart:math';
import 'dart:typed_data';

import 'embedding_codec.dart';
import 'similarity.dart';

/// Result of k-means: which group each matrix row is in, and the
/// normalised group centres.
class KMeansResult {
  const KMeansResult(this.groupOfRow, this.centres);

  /// `groupOfRow[row]` is in 0 until `centres.length`.
  final List<int> groupOfRow;
  final List<Float32List> centres;
}

/// Spherical k-means on normalised rows, as in the Python reference
/// (music-lora `tagger/mixes.py`): repeat [iterations] times: put each row
/// in the group of its most similar centre, and move each centre to the
/// normalised mean of its rows. A group that ends up empty keeps its old
/// centre.
///
/// Differences from the reference: the start centres are spread out
/// (k-means++) instead of plain random rows, and the random generator is
/// Dart's, so the groups can differ from the Python output for the same seed.
KMeansResult kMeans(EmbeddingMatrix matrix,
    {required int groupCount, required int iterations, required Random random}) {
  if (groupCount < 1 || groupCount > matrix.songCount) {
    throw ArgumentError('Cannot make $groupCount groups from '
        '${matrix.songCount} songs.');
  }
  var centres = _spreadOutStartCentres(matrix, groupCount, random);
  final groupOfRow = List<int>.filled(matrix.songCount, 0);
  for (var round = 0; round < iterations; round++) {
    _assignRows(matrix, centres, groupOfRow);
    centres = _moveCentres(matrix, centres, groupOfRow);
  }
  // As in the reference, the groups come from the last round's assignment
  // and the centres from the move that followed it.
  return KMeansResult(List.unmodifiable(groupOfRow), centres);
}

/// The squared distance between opposite unit vectors (cosine −1): no row
/// can be further than this from a centre.
const double _largestSquaredDistance = 4;

/// k-means++ start: the first centre is a random row; each next one is a
/// row picked with chance proportional to its squared distance from the
/// nearest centre so far. Plain random starts (the Python reference) can put
/// two centres in one clear group and never recover; this rarely does.
List<Float32List> _spreadOutStartCentres(
    EmbeddingMatrix matrix, int groupCount, Random random) {
  final chosenRows = [random.nextInt(matrix.songCount)];
  // For unit vectors, squared distance = 2 − 2 × cosine.
  final nearestSquaredDistance =
      List<double>.filled(matrix.songCount, _largestSquaredDistance);
  while (chosenRows.length < groupCount) {
    final newest = matrix.similaritiesTo(matrix.row(chosenRows.last));
    var total = 0.0;
    for (var row = 0; row < matrix.songCount; row++) {
      final distance = max(0.0, 2 - 2 * newest[row]);
      nearestSquaredDistance[row] = min(nearestSquaredDistance[row], distance);
      total += nearestSquaredDistance[row];
    }
    chosenRows.add(total == 0
        ? _firstUnchosenRow(matrix.songCount, chosenRows)
        : _weightedPick(nearestSquaredDistance, total, random));
  }
  return [for (final row in chosenRows) Float32List.fromList(matrix.row(row))];
}

int _weightedPick(List<double> weights, double total, Random random) {
  var remaining = random.nextDouble() * total;
  for (var row = 0; row < weights.length; row++) {
    remaining -= weights[row];
    if (remaining < 0) return row;
  }
  return weights.lastIndexWhere((w) => w > 0);
}

/// Only when every row equals a chosen centre (identical songs).
int _firstUnchosenRow(int rowCount, List<int> chosenRows) =>
    List<int>.generate(rowCount, (i) => i)
        .firstWhere((row) => !chosenRows.contains(row));

void _assignRows(
    EmbeddingMatrix matrix, List<Float32List> centres, List<int> groupOfRow) {
  final scoresByGroup = [for (final c in centres) matrix.similaritiesTo(c)];
  for (var row = 0; row < matrix.songCount; row++) {
    var best = 0;
    for (var group = 1; group < centres.length; group++) {
      if (scoresByGroup[group][row] > scoresByGroup[best][row]) best = group;
    }
    groupOfRow[row] = best;
  }
}

List<Float32List> _moveCentres(EmbeddingMatrix matrix,
    List<Float32List> oldCentres, List<int> groupOfRow) {
  final sums = [for (final _ in oldCentres) Float32List(matrix.dimensions)];
  final counts = List<int>.filled(oldCentres.length, 0);
  for (var row = 0; row < matrix.songCount; row++) {
    final group = groupOfRow[row];
    counts[group]++;
    final values = matrix.row(row);
    final sum = sums[group];
    for (var i = 0; i < values.length; i++) {
      sum[i] += values[i];
    }
  }
  return [
    for (var group = 0; group < oldCentres.length; group++)
      counts[group] == 0 ? oldCentres[group] : normalised(sums[group]),
  ];
}
