// Measures how smooth the "Shuffle by similarity" order is, next to a plain nearest-song order.
//
//   dart compile exe tool/shuffle_benchmark.dart -o /tmp/shuffle_benchmark
//   /tmp/shuffle_benchmark [embeddings.npy]
//
// Run it from the project folder: it reads the app's numbers from assets/config/tuning.json.
// It uses made-up songs (groups plus odd ones); a NumPy float32 file with one song per row adds a
// run on real embeddings. It prints numbers only.
//
// Columns: mean similarity between neighbours in the whole order, its first 80%, last 20%, last
// 10%, its first 10 steps and its 5 worst steps; how many neighbour pairs two shuffles from the
// same start song share; and the time per order.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:music_player/data/logic/shuffle_orders.dart';
import 'package:music_player/data/logic/similarity.dart';

typedef _Order = List<int> Function(EmbeddingMatrix matrix, int startSongId, Random random);

/// The app's own numbers.
final _tuning =
    jsonDecode(File('assets/config/tuning.json').readAsStringSync()) as Map<String, Object?>;
final _queueTuning = _tuning['queue'] as Map<String, Object?>;
final int _topCount = _queueTuning['similarityShuffleTopCount'] as int;
final int _fitInPercent = _queueTuning['similarityShuffleFitInPercent'] as int;
final double _twinSimilarity =
    ((_tuning['mixes'] as Map<String, Object?>)['duplicateSimilarity'] as num).toDouble();

final Map<String, _Order> _orders = {
  'nearest': _nearestOrder,
  'app': (matrix, start, random) => similarityOrder(
    matrix: matrix,
    songIds: matrix.songIds,
    pickFromTop: _topCount,
    fitInPercent: _fitInPercent,
    twinSimilarity: _twinSimilarity,
    random: random,
    startSongId: start,
  ),
};

void main(List<String> arguments) {
  for (final songCount in [30, 200, 650, 5000]) {
    _report('made up', _madeUpSongs(songCount));
  }
  for (final path in arguments) {
    _report('file', _readNpy(File(path)));
  }
}

/// Always one of the [_topCount] remaining songs most similar to the last one, to the end.
List<int> _nearestOrder(EmbeddingMatrix matrix, int startSongId, Random random) {
  final remaining = [
    for (final id in matrix.songIds)
      if (id != startSongId) id,
  ];
  final order = [startSongId];
  while (remaining.isNotEmpty) {
    final last = matrix.rowOf(order.last);
    final ranked = [
      for (var i = 0; i < remaining.length; i++)
        (index: i, score: matrix.dotRows(last, matrix.rowOf(remaining[i]))),
    ]..sort((a, b) => b.score.compareTo(a.score));
    final pick = random.nextInt(min(_topCount, ranked.length));
    order.add(remaining.removeAt(ranked[pick].index));
  }
  return order;
}

void _report(String name, EmbeddingMatrix matrix) {
  final songCount = matrix.songCount;
  final startCount = songCount > 1000 ? 2 : 20;
  stdout.writeln('\n$name, $songCount songs, $startCount start songs x 2 seeds');
  stdout.writeln('order    all    first80 last20 last10 start10 worst5 shared  ms');
  _orders.forEach((orderName, order) {
    final sums = List.filled(6, 0.0);
    var shared = 0.0;
    final watch = Stopwatch();
    for (var i = 0; i < startCount; i++) {
      final pairs = <Set<(int, int)>>[];
      for (final seed in [2 * i, 2 * i + 1]) {
        watch.start();
        final songIds = order(matrix, matrix.songIds[i * 37 % songCount], Random(seed));
        watch.stop();
        final steps = [
          for (var j = 1; j < songIds.length; j++) matrix.similarity(songIds[j - 1], songIds[j]),
        ];
        final n = steps.length;
        final parts = [
          steps,
          steps.take((n * 0.8).round()),
          steps.skip(n - (n * 0.2).ceil()),
          steps.skip(n - (n * 0.1).ceil()),
          steps.take(10),
          ([...steps]..sort()).take(5),
        ];
        for (var j = 0; j < parts.length; j++) {
          sums[j] += parts[j].reduce((a, b) => a + b) / parts[j].length;
        }
        pairs.add({
          for (var j = 1; j < songIds.length; j++)
            (min(songIds[j - 1], songIds[j]), max(songIds[j - 1], songIds[j])),
        });
      }
      shared += pairs[0].intersection(pairs[1]).length / pairs[0].length;
    }
    final orderCount = startCount * 2;
    stdout.writeln(
      '${orderName.padRight(8)} '
      '${sums.map((sum) => (sum / orderCount).toStringAsFixed(3)).join('  ')}  '
      '${(100 * shared / startCount).round()}%  '
      '${(watch.elapsedMicroseconds / 1000 / orderCount).toStringAsFixed(1)}',
    );
  });
}

/// Songs in groups of uneven size, some between two groups, and 8% unlike anything else.
EmbeddingMatrix _madeUpSongs(int songCount) {
  const dimensions = 1280;
  final random = Random(7);
  double normal() => sqrt(-2 * log(1 - random.nextDouble())) * cos(2 * pi * random.nextDouble());
  List<double> vector() => [for (var i = 0; i < dimensions; i++) normal()];
  final common = vector();
  final groups = [for (var i = 0; i < max(3, sqrt(songCount / 4).round()); i++) vector()];
  final embeddings = <int, Float32List>{};
  for (var id = 0; id < songCount; id++) {
    final own = vector();
    final isOdd = random.nextDouble() < 0.08;
    final group = groups[(groups.length * pow(random.nextDouble(), 1.5)).floor()];
    final other = groups[random.nextInt(groups.length)];
    final mix = random.nextDouble() * 0.5;
    embeddings[id] = Float32List.fromList([
      for (var i = 0; i < dimensions; i++)
        0.7 * common[i] + (isOdd ? own[i] : (1 - mix) * group[i] + mix * other[i] + 0.5 * own[i]),
    ]);
  }
  return EmbeddingMatrix.fromEmbeddings(embeddings);
}

EmbeddingMatrix _readNpy(File file) {
  final bytes = file.readAsBytesSync();
  final headerLength = ByteData.sublistView(bytes, 8, 10).getUint16(0, Endian.little);
  final header = ascii.decode(bytes.sublist(10, 10 + headerLength));
  final shape = RegExp(r"'<f4'.*\((\d+), (\d+)\)").firstMatch(header);
  if (shape == null) throw FormatException('Not a float32 table: $header');
  final dimensions = int.parse(shape[2]!);
  final values = Uint8List.fromList(bytes.sublist(10 + headerLength)).buffer.asFloat32List();
  return EmbeddingMatrix.fromEmbeddings({
    for (var row = 0; row < int.parse(shape[1]!); row++)
      row: Float32List.sublistView(values, row * dimensions, (row + 1) * dimensions),
  });
}
