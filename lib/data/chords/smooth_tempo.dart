import 'dart:math';

/// The beats on each side of a beat whose tempo is fitted for it.
const int _reach = 8;

/// A heard beat this far from the tempo around it no longer counts for it: a beat the tracker
/// placed wrongly, or the other side of a change of tempo.
const double _farUs = 60000;

/// Where the beats that count for the tempo around a beat weigh less than the first share of the
/// window, the music moves freely there (rubato) and the heard beat stays; from the second share on
/// the beat is on the tempo, and in between it is part of the way there, so the two meet smoothly.
const double _leastSupport = 0.4;
const double _fullSupport = 0.8;

/// The rounds that weigh the beats again by how near they are to the fitted tempo.
const int _fitRounds = 3;

/// With fewer heard beats than this the tempo around a beat is not known well enough.
const int _fewestBeats = 2 * _reach + 1;

/// [beats] (sorted, without doubles) without the small errors of the beat tracker, for a song whose
/// tempo drifts or changes: each beat is put on the steady tempo of the beats around it, the nearest
/// weighing most. Slow drift and changes of tempo stay; a beat the tracker placed a little early or
/// late moves back in step. Beats far from that tempo (a wrong beat, the other side of a sudden
/// change) do not count for it.
List<Duration> smoothBeats(List<Duration> beats) {
  if (beats.length < _fewestBeats) return beats;
  final times = [for (final beat in beats) beat.inMicroseconds.toDouble()];
  final numbers = _beatNumbers(times);
  final out = <Duration>[];
  for (var i = 0; i < times.length; i++) {
    final time = _fittedTime(numbers, times, i);
    final beat = Duration(microseconds: time.round());
    // Never out of order: then the heard beat is kept.
    out.add(out.isEmpty || beat > out.last ? beat : beats[i]);
  }
  return out;
}

/// The time of beat [i] on the tempo of the beats around it, as far as they follow one.
double _fittedTime(List<double> numbers, List<double> times, int i) {
  // Where the song starts or ends, the window keeps its size.
  final from = (i - _reach).clamp(0, times.length - 1 - 2 * _reach);
  final indices = [for (var j = from; j <= from + 2 * _reach; j++) j];
  final near = [for (final j in indices) _tricube((numbers[j] - numbers[i]).abs() / (_reach + 1))];
  final full = near.reduce((a, b) => a + b);
  var line = _medianLine(numbers, times, indices);
  var support = 1.0;
  for (var round = 0; round < _fitRounds; round++) {
    final weights = [
      for (final (k, j) in indices.indexed)
        near[k] * _bisquare((times[j] - line.start - line.period * numbers[j]) / _farUs),
    ];
    support = weights.reduce((a, b) => a + b) / full;
    if (support < _leastSupport) return times[i];
    final fitted = _weightedLine(numbers, times, indices, weights);
    if (fitted == null || fitted.period <= 0) return times[i];
    line = fitted;
  }
  final share = ((support - _leastSupport) / (_fullSupport - _leastSupport)).clamp(0.0, 1.0);
  return times[i] + share * (line.start + line.period * numbers[i] - times[i]);
}

double _tricube(double x) => x >= 1 ? 0 : pow(1 - x * x * x, 3).toDouble();

double _bisquare(double x) => x.abs() >= 1 ? 0 : pow(1 - x * x, 2).toDouble();

/// The number of each beat counted from the first: a hole of two beats skips a number. The tempo
/// it is counted in is that of the beats around it, so that a slower part keeps one beat per beat.
List<double> _beatNumbers(List<double> times) {
  final gaps = [for (var i = 1; i < times.length; i++) times[i] - times[i - 1]];
  final numbers = [0.0];
  for (var i = 0; i < gaps.length; i++) {
    final period = _median(gaps.sublist(max(0, i - _reach), min(gaps.length, i + _reach + 1)));
    numbers.add(numbers.last + max(1, (gaps[i] / period).round()));
  }
  return numbers;
}

/// A line that a few wrong beats do not move: the median tempo between beats half the window
/// apart, and the median start.
({double start, double period}) _medianLine(
  List<double> numbers,
  List<double> times,
  List<int> indices,
) {
  final apart = indices.length ~/ 2;
  final period = _median([
    for (var k = 0; k + apart < indices.length; k++)
      (times[indices[k + apart]] - times[indices[k]]) /
          (numbers[indices[k + apart]] - numbers[indices[k]]),
  ]);
  final start = _median([for (final i in indices) times[i] - period * numbers[i]]);
  return (start: start, period: period);
}

/// The weighted least-squares line through the beats [indices]; null without two beats that count.
({double start, double period})? _weightedLine(
  List<double> numbers,
  List<double> times,
  List<int> indices,
  List<double> weights,
) {
  var total = 0.0;
  var meanNumber = 0.0;
  var meanTime = 0.0;
  for (final (k, i) in indices.indexed) {
    total += weights[k];
    meanNumber += weights[k] * numbers[i];
    meanTime += weights[k] * times[i];
  }
  if (total <= 0) return null;
  meanNumber /= total;
  meanTime /= total;
  var spread = 0.0;
  var together = 0.0;
  for (final (k, i) in indices.indexed) {
    spread += weights[k] * (numbers[i] - meanNumber) * (numbers[i] - meanNumber);
    together += weights[k] * (numbers[i] - meanNumber) * (times[i] - meanTime);
  }
  if (spread <= 0) return null;
  final period = together / spread;
  return (start: meanTime - period * meanNumber, period: period);
}

double _median(List<double> values) {
  final sorted = [...values]..sort();
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
}
