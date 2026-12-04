import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/logic/embedding_codec.dart';
import 'package:music_player/data/logic/similarity.dart';

import 'test_kit.dart';

void main() {
  test('float32 blobs round-trip, little-endian', () {
    final values = Float32List.fromList([1.5, -2.25, 0]);
    final bytes = encodeEmbedding(values);
    expect(bytes.sublist(0, 4), [0x00, 0x00, 0xC0, 0x3F]); // 1.5f LE
    expect(decodeEmbedding(bytes), values);
    expect(() => decodeEmbedding(Uint8List(5)), throwsFormatException);
  });

  test('cosine similarity ignores length', () {
    final matrix = EmbeddingMatrix.fromEmbeddings({
      1: Float32List.fromList([3, 0]),
      2: Float32List.fromList([10, 0]),
      3: Float32List.fromList([1, 1]),
      4: Float32List.fromList([0, -2]),
    });
    expect(matrix.similarity(1, 2), closeTo(1, 1e-6));
    expect(matrix.similarity(1, 3), closeTo(sqrt1_2, 1e-6));
    expect(matrix.similarity(1, 4), closeTo(0, 1e-6));
    expect(matrix.similarity(3, 4), closeTo(-sqrt1_2, 1e-6));
  });

  test('most similar songs: best first, seed left out, ties by id', () {
    final matrix = EmbeddingMatrix.fromEmbeddings({
      5: Float32List.fromList([1, 0]),
      2: Float32List.fromList([1, 0]),
      3: Float32List.fromList([1, 0.2]),
      4: Float32List.fromList([0, 1]),
      1: Float32List.fromList([1, 0.05]),
    });
    final similar = mostSimilarSongs(matrix, 1, 3);
    expect([for (final s in similar) s.songId], [2, 5, 3]);
  });

  test('the background version gives the same answer', () async {
    final random = Random(3);
    final matrix = EmbeddingMatrix.fromEmbeddings({
      for (var id = 1; id <= 30; id++) id: axisEmbedding(id % 4, random),
    });
    final direct = mostSimilarSongs(matrix, 7, 5);
    final background = await mostSimilarSongsInBackground(matrix, 7, 5);
    expect([for (final s in background) s.songId],
        [for (final s in direct) s.songId]);
  });

  test('mismatched lengths are refused', () {
    expect(
        () => EmbeddingMatrix.fromEmbeddings({
              1: Float32List(2),
              2: Float32List(3),
            }),
        throwsArgumentError);
  });
}
