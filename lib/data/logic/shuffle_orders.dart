import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'similarity.dart';

/// "Shuffle": [songIds] in plain random order, each entry once. Songs by one artist are not kept
/// apart (user decision, 2026-12-04).
List<int> randomOrder(List<int> songIds, Random random) => [...songIds]..shuffle(random);

/// "Shuffle by similarity": [songIds] ordered so each next song is similar to the one before.
///
/// With [startSongId], that song of the list plays first. With [followsSongId], the order goes on
/// from that song, which plays right before it and is not part of it: the first pick is similar to
/// it, and its twins in the list are kept away from it. Without either, or when the song has no AI
/// tags, a random song of the list with tags starts. The order is built in two steps:
///
/// 1. Each next song is picked at random among the [pickFromTop] remaining songs most similar to
///    the last one, until [fitInPercent] % of the songs are left. Those are the songs that fitted
///    nowhere so far; in one row at the end they would jump from song to song.
/// 2. They go, in random order, each into the place between two songs where it fits best.
///
/// Twins are kept apart: the same song listed twice, or two recordings that are at least
/// [twinSimilarity] similar. They play one right after the other only when no other place is left.
///
/// Songs without AI tags go at the end, in random order, with a song listed twice kept apart there
/// too. Each entry of [songIds] is used once.
List<int> similarityOrder({
  required EmbeddingMatrix matrix,
  required List<int> songIds,
  required int pickFromTop,
  required int fitInPercent,
  required double twinSimilarity,
  required Random random,
  int? startSongId,
  int? followsSongId,
}) {
  if (startSongId != null && followsSongId != null) {
    throw ArgumentError('An order starts with a song or follows one, not both');
  }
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
  if (remaining.isEmpty) return _withCopiesApart(untagged, followsSongId, random);

  final follows = followsSongId != null && matrix.contains(followsSongId);
  final startIndex = startSongId == null ? -1 : remaining.indexOf(startSongId);
  final start = follows
      ? followsSongId
      : remaining.removeAt(startIndex >= 0 ? startIndex : random.nextInt(remaining.length));

  final path = _SimilarityPath(matrix, start, remaining, twinSimilarity);
  final fitInCount = remaining.length * fitInPercent ~/ 100;
  // A place between two songs needs two songs.
  while (path.remaining.isNotEmpty && (path.length < 2 || path.remaining.length > fitInCount)) {
    if (!path.addSimilar(pickFromTop, random)) break;
  }
  path.fitInRemaining(random, canChangeStart: startIndex < 0 && !follows);
  return [
    ...path.songIds.skip(follows ? 1 : 0),
    ..._withCopiesApart(untagged, path.songIds.last, random),
  ];
}

/// [songIds], which play after [followsSongId], with each song that comes right after a copy of
/// itself moved to a random place that has no copy beside it, as long as there is one.
List<int> _withCopiesApart(List<int> songIds, int? followsSongId, Random random) {
  final order = [...songIds];
  var i = 0;
  while (i < order.length) {
    final songId = order[i];
    int? before(int place) => place == 0 ? followsSongId : order[place - 1];
    if (before(i) != songId) {
      i++;
      continue;
    }
    order.removeAt(i);
    final places = [
      for (var place = 0; place <= order.length; place++)
        if (before(place) != songId && (place == order.length || order[place] != songId)) place,
    ];
    final place = places.isEmpty ? i : places[random.nextInt(places.length)];
    order.insert(place, songId);
    // Moved to the front or staying, it leaves the next song to check one place further on.
    if (place <= i) i++;
  }
  return order;
}

/// The order while [similarityOrder] builds it. Songs are numbered: 0 is the start song, the
/// others follow in list order.
class _SimilarityPath {
  _SimilarityPath(this._matrix, int startSongId, List<int> others, this._twinSimilarity)
    : _rows = [_matrix.rowOf(startSongId), for (final id in others) _matrix.rowOf(id)],
      remaining = [for (var i = 1; i <= others.length; i++) i] {
    _coarse = _CoarseSimilarity(_matrix, _rows);
  }

  /// This many songs or places that look best in the coarse comparison are compared exactly.
  static const int _shortlistCount = 48;

  final EmbeddingMatrix _matrix;
  final double _twinSimilarity;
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

  bool _isSameSong(int a, int b) => _rows[a] == _rows[b];

  /// Whether [a] and [b], which are [similarity] similar, are one song or one recording.
  bool _areTwins(int a, int b, double similarity) =>
      _isSameSong(a, b) || similarity >= _twinSimilarity;

  /// Adds one of the [pickFromTop] remaining songs most similar to the last one, at random.
  /// Twins of the last one are left out; when nothing else remains it adds none and returns false.
  bool addSimilar(int pickFromTop, Random random) {
    final last = _songs.last;
    final shortlist = _Best(max(_shortlistCount, pickFromTop));
    for (var i = 0; i < remaining.length; i++) {
      if (_isSameSong(last, remaining[i])) continue;
      shortlist.offer(i, _coarse.between(last, remaining[i]));
    }
    var best = _mostSimilar(shortlist.kept, pickFromTop);
    if (best.count == 0 && shortlist.isFull) {
      best = _mostSimilar(Iterable.generate(remaining.length), pickFromTop);
    }
    if (best.count == 0) return false;
    final pick = random.nextInt(best.count);
    _links.add(best.scores[pick]);
    _songs.add(remaining.removeAt(best.items[pick]));
    return true;
  }

  /// The [count] best of these [indexes] of [remaining], compared exactly with the last song.
  _Best _mostSimilar(Iterable<int> indexes, int count) {
    final last = _songs.last;
    final best = _Best(count);
    for (final index in indexes) {
      final similarity = _similarity(last, remaining[index]);
      if (!_areTwins(last, remaining[index], similarity)) best.offer(index, similarity);
    }
    return best;
  }

  /// Puts each remaining song, in random order, between two neighbours ([_fitIn]). Not after the
  /// last song: a song unlike all others costs least there, so the odd songs would gather at the
  /// end again.
  ///
  /// A song with a twin at every place waits until the others are in. When there is still no
  /// place it goes last, or first if that keeps it from its twin and [canChangeStart].
  void fitInRemaining(Random random, {required bool canChangeStart}) {
    remaining.shuffle(random);
    final waiting = <int>[];
    for (final song in remaining) {
      if (!_fitIn(song)) waiting.add(song);
    }
    for (final song in waiting) {
      if (_fitIn(song)) continue;
      final toFirst = _similarity(song, _songs.first);
      final toLast = _similarity(song, _songs.last);
      final goesFirst =
          canChangeStart &&
          _areTwins(song, _songs.last, toLast) &&
          !_areTwins(song, _songs.first, toFirst);
      _songs.insert(goesFirst ? 0 : _songs.length, song);
      _links.insert(goesFirst ? 0 : _links.length, goesFirst ? toFirst : toLast);
    }
    remaining.clear();
  }

  /// Puts [song] between the two neighbours where the similarities gain most (or lose least), but
  /// not beside a twin. Returns false when there is no such place.
  bool _fitIn(int song) {
    final shortlist = _Best(_shortlistCount);
    var toLeft = _coarse.between(song, _songs.first);
    for (var i = 0; i < _links.length; i++) {
      final toRight = _coarse.between(song, _songs[i + 1]);
      if (!_isSameSong(song, _songs[i]) && !_isSameSong(song, _songs[i + 1])) {
        shortlist.offer(i, toLeft + toRight - _links[i]);
      }
      toLeft = toRight;
    }
    var place = _bestPlace(song, shortlist.kept);
    if (place == null && shortlist.isFull) {
      place = _bestPlace(song, Iterable.generate(_links.length));
    }
    if (place == null) return false;
    _links[place] = _similarity(song, _songs[place]);
    _links.insert(place + 1, _similarity(song, _songs[place + 1]));
    _songs.insert(place + 1, song);
    return true;
  }

  /// The best of these [places] for [song], compared exactly. Place 0 is after the first song.
  int? _bestPlace(int song, Iterable<int> places) {
    final best = _Best(1);
    for (final place in places) {
      final left = _songs[place];
      final right = _songs[place + 1];
      final toLeft = _similarity(song, left);
      final toRight = _similarity(song, right);
      if (_areTwins(song, left, toLeft) || _areTwins(song, right, toRight)) continue;
      best.offer(place, toLeft + toRight - _links[place]);
    }
    return best.count == 0 ? null : best.items.first;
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

  bool get isFull => count == size;

  /// The items kept, best first.
  Iterable<int> get kept => items.take(count);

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
  required double twinSimilarity,
  required int randomSeed,
  int? startSongId,
  int? followsSongId,
}) => Isolate.run(
  () => similarityOrder(
    matrix: matrix,
    songIds: songIds,
    pickFromTop: pickFromTop,
    fitInPercent: fitInPercent,
    twinSimilarity: twinSimilarity,
    random: Random(randomSeed),
    startSongId: startSongId,
    followsSongId: followsSongId,
  ),
);
