import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'similarity.dart';

/// "Shuffle": [songIds] in plain random order, each entry once. Songs by one artist are not kept
/// apart (user decision, 2026-12-04).
List<int> randomOrder(List<int> songIds, Random random) => [...songIds]..shuffle(random);

/// "Shuffle by similarity": [songIds] ordered so each next song is similar to the one before.
///
/// The order starts from [startSongId]: when it is in [songIds] and has AI tags it plays first;
/// when it is not in the list but has tags (the song playing now), the first pick is similar to
/// it. Otherwise a random song of the list with tags starts. It is built in two steps:
///
/// 1. Each next song is picked at random among the [pickFromTop] remaining songs most similar to
///    the last one, until [fitInPercent] % of the songs are left. Those are the songs that fitted
///    nowhere so far; in one row at the end they would jump from song to song.
/// 2. They go, in random order, each into the place between two songs where it fits best.
///
/// Songs without AI tags go at the end, in random order. Each entry of [songIds] is used once.
List<int> similarityOrder({
  required EmbeddingMatrix matrix,
  required List<int> songIds,
  required int pickFromTop,
  required int fitInPercent,
  required Random random,
  int? startSongId,
}) {
  if (pickFromTop < 1) {
    throw ArgumentError.value(pickFromTop, 'pickFromTop', 'must be at least 1');
  }
  if (fitInPercent < 0 || fitInPercent > 100) {
    throw ArgumentError.value(fitInPercent, 'fitInPercent', 'must be 0 to 100');
  }
  // Entries, not ids, so a song listed twice is placed twice.
  final remaining = <int>[];
  final untagged = <int>[];
  for (final songId in songIds) {
    (matrix.contains(songId) ? remaining : untagged).add(songId);
  }
  untagged.shuffle(random);
  if (remaining.isEmpty) return untagged;

  final startIndex = startSongId == null ? -1 : remaining.indexOf(startSongId);
  final startsOutside = startIndex < 0 && startSongId != null && matrix.contains(startSongId);
  final start = startsOutside
      ? startSongId
      : remaining.removeAt(startIndex >= 0 ? startIndex : random.nextInt(remaining.length));

  final path = _SimilarityPath(matrix, start, remaining);
  final fitInCount = remaining.length * fitInPercent ~/ 100;
  // A place between two songs needs two songs.
  while (path.remaining.isNotEmpty && (path.length < 2 || path.remaining.length > fitInCount)) {
    path.addSimilar(pickFromTop, random);
  }
  path.fitInRemaining(random);
  return [...path.songIds.skip(startsOutside ? 1 : 0), ...untagged];
}

/// The order while [similarityOrder] builds it. Songs are numbered: 0 is the start song, the
/// others follow in list order.
class _SimilarityPath {
  _SimilarityPath(this._matrix, int startSongId, List<int> others)
    : _rows = [_matrix.rowOf(startSongId), for (final id in others) _matrix.rowOf(id)],
      remaining = [for (var i = 1; i <= others.length; i++) i] {
    _coarse = _CoarseSimilarity(_matrix, _rows);
  }

  /// This many songs or places that look best in the coarse comparison are compared exactly.
  static const int _shortlistCount = 48;

  final EmbeddingMatrix _matrix;
  final List<int> _rows;
  late final _CoarseSimilarity _coarse;

  /// Songs not placed yet.
  final List<int> remaining;
  final List<int> _songs = [0];

  /// Similarity of each placed song to the one after it.
  final List<double> _links = [];

  int get length => _songs.length;

  Iterable<int> get songIds => _songs.map((song) => _matrix.songIds[_rows[song]]);

  double _similarity(int a, int b) => _matrix.dotRows(_rows[a], _rows[b]);

  /// Adds one of the [pickFromTop] remaining songs most similar to the last one, at random.
  void addSimilar(int pickFromTop, Random random) {
    final last = _songs.last;
    final shortlist = _Best(max(_shortlistCount, pickFromTop));
    for (var i = 0; i < remaining.length; i++) {
      shortlist.offer(i, _coarse.between(last, remaining[i]));
    }
    final best = _Best(pickFromTop);
    for (var i = 0; i < shortlist.count; i++) {
      final index = shortlist.items[i];
      best.offer(index, _similarity(last, remaining[index]));
    }
    final pick = random.nextInt(best.count);
    _links.add(best.scores[pick]);
    _songs.add(remaining.removeAt(best.items[pick]));
  }

  /// Puts each remaining song, in random order, between the two neighbours where the
  /// similarities gain most (or lose least). Never after the last song: a song unlike all others
  /// costs least there, so the odd songs would gather at the end again.
  void fitInRemaining(Random random) {
    remaining.shuffle(random);
    for (final song in remaining) {
      final shortlist = _Best(_shortlistCount);
      var toLeft = _coarse.between(song, _songs.first);
      for (var i = 0; i < _links.length; i++) {
        final toRight = _coarse.between(song, _songs[i + 1]);
        shortlist.offer(i, toLeft + toRight - _links[i]);
        toLeft = toRight;
      }
      final best = _Best(1);
      for (var i = 0; i < shortlist.count; i++) {
        final place = shortlist.items[i];
        best.offer(
          place,
          _similarity(song, _songs[place]) + _similarity(song, _songs[place + 1]) - _links[place],
        );
      }
      final place = best.items.first;
      _links[place] = _similarity(song, _songs[place]);
      _links.insert(place + 1, _similarity(song, _songs[place + 1]));
      _songs.insert(place + 1, song);
    }
    remaining.clear();
  }
}

/// The [size] highest scores offered so far, best first; on a tie the earlier offer wins, so a
/// seed always gives one order.
class _Best {
  _Best(this.size) : items = Int32List(size), scores = Float64List(size);

  final int size;
  final Int32List items;
  final Float64List scores;
  int count = 0;

  void offer(int item, double score) {
    if (count == size && score <= scores[count - 1]) return;
    var i = count < size ? count++ : size - 1;
    for (; i > 0 && scores[i - 1] < score; i--) {
      scores[i] = scores[i - 1];
      items[i] = items[i - 1];
    }
    scores[i] = score;
    items[i] = item;
  }
}

/// Similarities that are about right and about ten times quicker to compute: each embedding is
/// shortened to [_dimensions] numbers by adding its values up in groups, each value with a fixed
/// random sign.
class _CoarseSimilarity {
  _CoarseSimilarity(EmbeddingMatrix matrix, List<int> rows)
    : _values = Float32x4List(rows.length * _blocks) {
    // The signs only need to look random; a fixed seed gives every shuffle the same ones.
    final signRandom = Random(1);
    final signs = [for (var i = 0; i < matrix.dimensions; i++) signRandom.nextBool() ? 1.0 : -1.0];
    final values = Float32List.view(_values.buffer);
    for (var i = 0; i < rows.length; i++) {
      final row = matrix.row(rows[i]);
      final offset = i * _dimensions;
      for (var j = 0; j < row.length; j++) {
        values[offset + j % _dimensions] += signs[j] * row[j];
      }
    }
  }

  static const int _dimensions = 128;

  /// Four numbers at a time.
  static const int _blocks = _dimensions ~/ 4;

  final Float32x4List _values;

  double between(int a, int b) {
    final offsetA = a * _blocks;
    final offsetB = b * _blocks;
    var sum = Float32x4.zero();
    for (var i = 0; i < _blocks; i++) {
      sum += _values[offsetA + i] * _values[offsetB + i];
    }
    return sum.x + sum.y + sum.z + sum.w;
  }
}

/// [similarityOrder] in a background isolate: it compares every song with every other one,
/// which takes far longer than a frame for a whole library.
Future<List<int>> similarityOrderInBackground({
  required EmbeddingMatrix matrix,
  required List<int> songIds,
  required int pickFromTop,
  required int fitInPercent,
  required int randomSeed,
  int? startSongId,
}) => Isolate.run(
  () => similarityOrder(
    matrix: matrix,
    songIds: songIds,
    pickFromTop: pickFromTop,
    fitInPercent: fitInPercent,
    random: Random(randomSeed),
    startSongId: startSongId,
  ),
);
