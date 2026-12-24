import 'dart:math' as math;
import 'dart:typed_data';

/// Number of values in one song embedding (Essentia Discogs-EffNet).
const int embeddingSize = 1280;

/// The model that makes the embeddings and tags (Kotlin `EssentiaModels.EFFNET_FILE`, and the
/// computer's tagger). Backups name it: results of two models can't be compared.
const String embeddingModel = 'discogs-effnet-bsdynamic-1';

/// Bytes of one float32 value.
const int _bytesPerFloat = 4;

/// Bytes of one stored song embedding.
const int embeddingBytes = embeddingSize * _bytesPerFloat;

/// Embeddings are stored as little-endian float32 bytes, in the database
/// blob and in a backup's `embeddings.bin`.
Uint8List encodeEmbedding(Float32List values) {
  final bytes = ByteData(values.length * _bytesPerFloat);
  for (var i = 0; i < values.length; i++) {
    bytes.setFloat32(i * _bytesPerFloat, values[i], Endian.little);
  }
  return bytes.buffer.asUint8List();
}

/// Reads little-endian float32 bytes. Throws [FormatException] when the
/// length is not a whole number of floats.
Float32List decodeEmbedding(Uint8List bytes) {
  if (bytes.length % _bytesPerFloat != 0) {
    throw FormatException(
        'Embedding has ${bytes.length} bytes, not a multiple of 4.');
  }
  final data = ByteData.sublistView(bytes);
  final values = Float32List(bytes.length ~/ _bytesPerFloat);
  for (var i = 0; i < values.length; i++) {
    values[i] = data.getFloat32(i * _bytesPerFloat, Endian.little);
  }
  return values;
}

/// Returns a copy of [values] scaled to length 1 (all zeros stay zeros).
Float32List normalised(Float32List values) {
  final result = Float32List(values.length);
  writeNormalised(values, result, 0);
  return result;
}

/// Writes [values] scaled to length 1 into [target] from [offset] on. [target] holds zeros there,
/// and keeps them when all of [values] are zero.
void writeNormalised(Float32List values, Float32List target, int offset) {
  var sumOfSquares = 0.0;
  for (final v in values) {
    sumOfSquares += v * v;
  }
  if (sumOfSquares == 0) return;
  final scale = 1 / math.sqrt(sumOfSquares);
  for (var i = 0; i < values.length; i++) {
    target[offset + i] = values[i] * scale;
  }
}
