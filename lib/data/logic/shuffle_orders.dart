import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'similarity.dart';

/// "Shuffle": [songIds] in plain random order, each entry once. Songs by one artist are not kept
/// apart (user decision, 2026-12-04).
List<int> randomOrder(List<int> songIds, Random random) => [...songIds]..shuffle(random);

/// "Shuffle by similarity": [songIds] ordered so each next song is similar to the one before.
///
/// With [startSongId], that song of the list plays first. With [followsSongIds], the order goes on
/// from those songs (the one that plays, then the ones added after it), which are not part of it: the
/// first pick is similar to the last of them, and their twins in the list are kept away from them.
/// Without either, or when none of them has AI tags, a random song of the list with tags starts. The
/// order is built in three steps:
///
/// 1. Each next song is picked at random among the [pickFromTop] remaining songs most similar to
///    the last one, until [fitInPercent] % of the songs are left. Those are the songs that fitted
///    nowhere so far; in one row at the end they would jump from song to song.
/// 2. They go, in random order, each into the place between two songs where it fits best.
/// 3. The twins of songs that already have a place go in last, far from them ([_leastDistance]), each
///    where it fits best there.
///
/// Twins are the same song listed twice, or two recordings that are at least [twinSimilarity]
/// similar. Nothing is as similar to what plays as its twin, so a rule that only kept them from
/// playing one right after the other let the twin come two songs later.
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
  List<int> followsSongIds = const [],
}) {
  if (startSongId != null && followsSongIds.isNotEmpty) {
    throw ArgumentError('An order starts with a song or follows others, not both');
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
  if (remaining.isEmpty) return _randomWithCopiesApart(untagged, followsSongIds, random);

  final follows = followsSongIds.where(matrix.contains).toList();
  final startIndex = startSongId == null ? -1 : remaining.indexOf(startSongId);
  final starts = follows.isNotEmpty
      ? follows
      : [remaining.removeAt(startIndex >= 0 ? startIndex : random.nextInt(remaining.length))];

  final path = _SimilarityPath(
    matrix,
    starts,
    remaining,
    twinSimilarity,
    fixedCount: follows.isNotEmpty || startIndex >= 0 ? starts.length : 0,
  );
  final fitInCount = remaining.length * fitInPercent ~/ 100;
  // A place between two songs needs two songs.
  while (path.length <= starts.length || path.remaining.length > fitInCount) {
    if (!path.addSimilar(pickFromTop, random)) break;
  }
  path.fitInRemaining(random);
  final tagged = path.songIds.skip(follows.length).toList();
  return [
    ...tagged,
    ..._randomWithCopiesApart(untagged, [...followsSongIds, ...tagged], random),
  ];
}

/// [songIds] in random order after [before], with the copies of a song far apart.
List<int> _randomWithCopiesApart(List<int> songIds, List<int> before, Random random) {
  final order = [...before];
  final placed = before.toSet();
  final copies = <int>[];
  for (final songId in [...songIds]..shuffle(random)) {
    placed.add(songId) ? order.add(songId) : copies.add(songId);
  }
  for (final copy in copies) {
    final distances = _distances(order, (songId) => songId == copy);
    final least = _leastDistance(distances.skip(before.length));
    final places = [
      for (var place = before.length; place <= order.length; place++)
        if (distances[place] >= least) place,
    ];
    order.insert(places[random.nextInt(places.length)], copy);
  }
  return _withoutRepeats(order.sublist(before.length), before.lastOrNull, random);
}

/// How far from its nearest twin a song would play at each place of [order]: place 0 is before the
/// first song, and there is one more place than songs. A place beside a twin is 1.
List<int> _distances<T>(List<T> order, bool Function(T song) isTwin) {
  final none = order.length + 1;
  final distances = List.filled(none, none);
  var distance = none;
  for (var place = 0; place < order.length; place++) {
    distance = isTwin(order[place]) ? 1 : distance + 1;
    distances[place + 1] = min(none, distance);
  }
  distance = none;
  for (var place = order.length - 1; place >= 0; place--) {
    distance = isTwin(order[place]) ? 1 : distance + 1;
    distances[place] = min(distances[place], distance);
  }
  return distances;
}

/// A twin may go to every place that is at least half as far from the others as the farthest place:
/// late enough not to feel like a repeat, with room to choose where it fits. Never beside one while
/// there is another place.
int _leastDistance(Iterable<int> distances) {
  final farthest = distances.reduce(max);
  return max(min(2, farthest), (farthest / 2).ceil());
}

/// [songIds], which play after [followsSongId], with each song that comes right after a copy of
/// itself moved to a random place that has no copy beside it, as long as there is one: in a list of
/// little else, one copy can take the place that another one needs.
List<int> _withoutRepeats(List<int> songIds, int? followsSongId, Random random) {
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

/// The order while [similarityOrder] builds it. Songs are numbered: first the ones it starts with,
/// then the others in list order.
class _SimilarityPath {
  _SimilarityPath(
    this._matrix,
    List<int> startSongIds,
    List<int> others,
    this._twinSimilarity, {
    required this.fixedCount,
  }) : _rows = [for (final id in startSongIds.followedBy(others)) _matrix.rowOf(id)],
       _songs = [for (var i = 0; i < startSongIds.length; i++) i],
       remaining = [for (var i = 0; i < others.length; i++) startSongIds.length + i] {
    _coarse = _CoarseSimilarity(_matrix, _rows);
    for (var i = 1; i < _songs.length; i++) {
      _links.add(_similarity(_songs[i - 1], _songs[i]));
      _setAsideTwinsOf(_songs[i - 1]);
    }
  }

  /// This many songs or places that look best in the coarse comparison are compared exactly.
  static const int _shortlistCount = 48;

  final EmbeddingMatrix _matrix;
  final double _twinSimilarity;
  final List<int> _rows;
  late final _CoarseSimilarity _coarse;

  /// So many of the first songs stay first.
  final int fixedCount;

  /// Songs not placed yet, without [_twins].
  final List<int> remaining;

  /// Songs not placed yet that are twins of placed ones.
  final List<int> _twins = [];
  final List<int> _songs;

  /// Similarity of each placed song to the one after it.
  final List<double> _links = [];

  int get length => _songs.length;

  Iterable<int> get songIds => _songs.map((song) => _matrix.songIds[_rows[song]]);

  double _similarity(int a, int b) => _matrix.dotRows(_rows[a], _rows[b]);

  /// Whether [a] and [b] are one song or one recording. [coarse] is their coarse similarity: it
  /// rules nearly all songs out, so this costs next to nothing.
  bool _areTwins(int a, int b, double coarse) =>
      _rows[a] == _rows[b] ||
      _coarse.canBeAsSimilarAs(_twinSimilarity, a, b, coarse) &&
          _similarity(a, b) >= _twinSimilarity;

  void _setAsideTwinsOf(int song) => remaining.removeWhere((other) {
    final isTwin = _areTwins(song, other, _coarse.between(song, other));
    if (isTwin) _twins.add(other);
    return isTwin;
  });

  /// Adds one of the [pickFromTop] remaining songs most similar to the last one, at random. The
  /// twins of the last one are set aside; when nothing else remains it adds none and returns false.
  bool addSimilar(int pickFromTop, Random random) {
    final last = _songs.last;
    final shortlist = _Best(max(_shortlistCount, pickFromTop));
    var keptCount = 0;
    for (final song in remaining) {
      final coarse = _coarse.between(last, song);
      if (_areTwins(last, song, coarse)) {
        _twins.add(song);
        continue;
      }
      shortlist.offer(keptCount, coarse);
      if (remaining[keptCount] != song) remaining[keptCount] = song;
      keptCount++;
    }
    remaining.length = keptCount;
    if (keptCount == 0) return false;
    final best = _Best(pickFromTop);
    for (final index in shortlist.kept) {
      best.offer(index, _similarity(last, remaining[index]));
    }
    final pick = random.nextInt(best.count);
    _links.add(best.scores[pick]);
    _songs.add(remaining.removeAt(best.items[pick]));
    return true;
  }

  /// Puts each remaining song, in random order, between the two neighbours where it fits best. Not
  /// after the last song: a song unlike all others costs least there, so the odd songs would gather
  /// at the end again. Then the twins, far from the songs they are twins of.
  void fitInRemaining(Random random) {
    remaining.shuffle(random);
    for (final song in remaining) {
      if (!_fitIn(song)) _twins.add(song);
    }
    remaining.clear();
    _twins.shuffle(random);
    _twins.forEach(_fitInTwin);
    _twins.clear();
  }

  /// Returns false when a twin of [song] has a place, or there are no two songs to go between.
  bool _fitIn(int song) {
    final similarities = _similaritiesTo(song);
    if (similarities.hasTwin) return false;
    final firstPlace = max(1, fixedCount);
    if (firstPlace >= _songs.length) return false;
    _insertAtBest(song, similarities, firstPlace, _songs.length - 1, (_) => true);
    return true;
  }

  /// A twin can also go last, or first when no song has to stay there: that may be the farthest.
  void _fitInTwin(int song) {
    final similarities = _similaritiesTo(song);
    final distances = _distances(similarities.isTwin, (isTwin) => isTwin);
    final least = _leastDistance(distances.skip(fixedCount));
    _insertAtBest(
      song,
      similarities,
      fixedCount,
      _songs.length,
      (place) => distances[place] >= least,
    );
  }

  ({Float64List coarse, List<bool> isTwin, bool hasTwin}) _similaritiesTo(int song) {
    final coarse = Float64List(_songs.length);
    final isTwin = List.filled(_songs.length, false);
    var hasTwin = false;
    for (var i = 0; i < _songs.length; i++) {
      coarse[i] = _coarse.between(song, _songs[i]);
      if (_areTwins(song, _songs[i], coarse[i])) hasTwin = isTwin[i] = true;
    }
    return (coarse: coarse, isTwin: isTwin, hasTwin: hasTwin);
  }

  /// Puts [song] at the place, of those from [first] to [last] that [isAllowed], where the
  /// similarities between neighbours gain most (or lose least).
  void _insertAtBest(
    int song,
    ({Float64List coarse, List<bool> isTwin, bool hasTwin}) similarities,
    int first,
    int last,
    bool Function(int place) isAllowed,
  ) {
    final count = _songs.length;
    double linkAt(int place) => place > 0 && place < count ? _links[place - 1] : 0;
    final coarse = similarities.coarse;
    final shortlist = _Best(_shortlistCount);
    for (var place = first; place <= last; place++) {
      if (!isAllowed(place)) continue;
      final toBefore = place > 0 ? coarse[place - 1] : 0.0;
      final toAfter = place < count ? coarse[place] : 0.0;
      shortlist.offer(place, toBefore + toAfter - linkAt(place));
    }
    final best = _Best(1);
    for (final place in shortlist.kept) {
      final toBefore = place > 0 ? _similarity(song, _songs[place - 1]) : 0.0;
      final toAfter = place < count ? _similarity(song, _songs[place]) : 0.0;
      best.offer(place, toBefore + toAfter - linkAt(place));
    }
    _insert(song, best.items.first);
  }

  void _insert(int song, int place) {
    final hasBefore = place > 0;
    final hasAfter = place < _songs.length;
    final links = [
      if (hasBefore) _similarity(_songs[place - 1], song),
      if (hasAfter) _similarity(song, _songs[place]),
    ];
    final firstLink = hasBefore ? place - 1 : 0;
    _links.replaceRange(firstLink, hasBefore && hasAfter ? place : firstLink, links);
    _songs.insert(place, song);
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
    : _values = Float32x4List(rows.length * _blocks),
      _squares = Float64List(rows.length) {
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
    for (var i = 0; i < rows.length; i++) {
      _squares[i] = between(i, i);
    }
  }

  static const int _dimensions = 128;

  /// Four numbers at a time.
  static const int _blocks = _dimensions ~/ 4;

  /// The shortened numbers of two songs are this much farther apart than the songs only by a very
  /// rare chance: the squared distance keeps its size within about an eighth.
  static const double _distanceMargin = 2;

  final Float32x4List _values;

  /// Each song's similarity to itself: near 1, because the numbers are shortened.
  final Float64List _squares;

  /// Whether songs [a] and [b], whose similarity here is [coarse], can really be [similarity]
  /// similar. A distance between two songs that are nearly the same keeps its size far better than
  /// a similarity does.
  bool canBeAsSimilarAs(double similarity, int a, int b, double coarse) =>
      _squares[a] + _squares[b] - 2 * coarse <= _distanceMargin * (2 - 2 * similarity) + _rounding;

  /// The numbers are 32-bit, so a song is not exactly 0 from its copy.
  static const double _rounding = 1e-4;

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
  List<int> followsSongIds = const [],
}) => Isolate.run(
  () => similarityOrder(
    matrix: matrix,
    songIds: songIds,
    pickFromTop: pickFromTop,
    fitInPercent: fitInPercent,
    twinSimilarity: twinSimilarity,
    random: Random(randomSeed),
    startSongId: startSongId,
    followsSongIds: followsSongIds,
  ),
);
