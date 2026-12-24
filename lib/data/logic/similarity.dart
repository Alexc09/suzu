import 'dart:isolate';
import 'dart:typed_data';

import 'embedding_codec.dart';

/// All song embeddings in one flat block, each row normalised to length 1,
/// so the dot product of two rows is their cosine similarity.
///
/// Rows are in [songIds] order. Plain data, so it can be sent to an isolate.
class EmbeddingMatrix {
  EmbeddingMatrix._(this.songIds, this.values, this.dimensions)
      : _rowBySongId = {
          for (var row = 0; row < songIds.length; row++) songIds[row]: row,
        };

  /// Builds the matrix from raw (not yet normalised) embeddings. Every
  /// embedding must have the same length.
  factory EmbeddingMatrix.fromEmbeddings(Map<int, Float32List> bySongId) {
    final songIds = bySongId.keys.toList()..sort();
    final builder = EmbeddingMatrixBuilder(songIds.length);
    for (final songId in songIds) {
      builder.add(songId, bySongId[songId]!);
    }
    return builder.build();
  }

  final List<int> songIds;
  final Float32List values;
  final int dimensions;
  final Map<int, int> _rowBySongId;

  int get songCount => songIds.length;

  bool contains(int songId) => _rowBySongId.containsKey(songId);

  /// Row index of [songId]; throws if the song has no embedding.
  int rowOf(int songId) {
    final row = _rowBySongId[songId];
    if (row == null) {
      throw ArgumentError('Song $songId has no embedding.');
    }
    return row;
  }

  /// A view of one normalised row.
  Float32List row(int rowIndex) => Float32List.sublistView(
      values, rowIndex * dimensions, (rowIndex + 1) * dimensions);

  /// Cosine similarity of two songs.
  double similarity(int songIdA, int songIdB) =>
      dotRows(rowOf(songIdA), rowOf(songIdB));

  double dotRows(int rowA, int rowB) {
    final a = rowA * dimensions;
    final b = rowB * dimensions;
    var sum = 0.0;
    for (var i = 0; i < dimensions; i++) {
      sum += values[a + i] * values[b + i];
    }
    return sum;
  }

  /// Dot product of every row with [query] (which should be normalised):
  /// one pass over the whole block, result in row order.
  Float64List similaritiesTo(Float32List query) {
    if (query.length != dimensions) {
      throw ArgumentError(
          'Query has ${query.length} values; expected $dimensions.');
    }
    final result = Float64List(songCount);
    for (var row = 0; row < songCount; row++) {
      final offset = row * dimensions;
      var sum = 0.0;
      for (var i = 0; i < dimensions; i++) {
        sum += values[offset + i] * query[i];
      }
      result[row] = sum;
    }
    return result;
  }

  /// Similarity of every song to [songId], in row order.
  Float64List similaritiesToSong(int songId) =>
      similaritiesTo(row(rowOf(songId)));
}

/// Builds an [EmbeddingMatrix] song by song, so that the raw embeddings need not all be in memory
/// at once.
class EmbeddingMatrixBuilder {
  /// Makes room for [maxSongCount] songs with the first one.
  EmbeddingMatrixBuilder(this.maxSongCount);

  final int maxSongCount;
  final _songIds = <int>[];
  var _values = Float32List(0);
  var _dimensions = 0;

  /// Adds a raw (not yet normalised) embedding. Songs come in ascending id order, and every
  /// embedding must have the same length.
  void add(int songId, Float32List embedding) {
    if (_songIds.isEmpty) {
      _dimensions = embedding.length;
      _values = Float32List(maxSongCount * _dimensions);
    }
    if (embedding.length != _dimensions) {
      throw ArgumentError('Song $songId has ${embedding.length} '
          'values; expected $_dimensions.');
    }
    writeNormalised(embedding, _values, _songIds.length * _dimensions);
    _songIds.add(songId);
  }

  EmbeddingMatrix build() {
    final length = _songIds.length * _dimensions;
    return EmbeddingMatrix._(
      List.unmodifiable(_songIds),
      // Fewer songs than there was room for: give the rest of the room back.
      length == _values.length ? _values : _values.sublist(0, length),
      _dimensions,
    );
  }
}

/// A song and its similarity to a query.
class SimilarSong {
  const SimilarSong(this.songId, this.similarity);
  final int songId;
  final double similarity;

  @override
  String toString() => 'SimilarSong($songId, ${similarity.toStringAsFixed(3)})';
}

/// The [limit] songs most similar to [songId] (itself excluded), best first;
/// ties go to the lower song id.
List<SimilarSong> mostSimilarSongs(
    EmbeddingMatrix matrix, int songId, int limit) {
  final scores = matrix.similaritiesToSong(songId);
  final ranked = <SimilarSong>[
    for (var row = 0; row < matrix.songCount; row++)
      if (matrix.songIds[row] != songId)
        SimilarSong(matrix.songIds[row], scores[row]),
  ]..sort((a, b) {
      final bySimilarity = b.similarity.compareTo(a.similarity);
      return bySimilarity != 0 ? bySimilarity : a.songId.compareTo(b.songId);
    });
  return ranked.take(limit).toList();
}

/// [mostSimilarSongs] in a background isolate (one pass over all songs can
/// take longer than a frame on a phone).
Future<List<SimilarSong>> mostSimilarSongsInBackground(
        EmbeddingMatrix matrix, int songId, int limit) =>
    Isolate.run(() => mostSimilarSongs(matrix, songId, limit));
