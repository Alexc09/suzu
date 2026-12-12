/// A heard beat further than this from the steady beats is out of step with them.
const Duration _nearSteadyBeat = Duration(milliseconds: 40);

/// The share of heard beats in the steady part that may be out of step: a few beats the tracker
/// placed badly, not a change of tempo.
const double _mostOutOfStep = 0.02;

/// The share of the heard beats that the steady part must hold at the least.
const double _leastSteadyShare = 0.5;

/// With fewer heard beats than this the tempo is not known well enough.
const int _fewestBeats = 16;

/// The rounds that fit the line again on the beats near it.
const int _fitRounds = 3;

/// [beats] (sorted, without doubles) with one tempo and one start for the song, when every heard
/// beat but a few is near it: from the first to the last heard beat near it, and on to the start and
/// the end of the song when every beat there is near it too. A free start or end (the beat tracker
/// finding its way in, a slower ending) keeps the beats as heard. Null when the tempo changes or
/// drifts in the middle (live music, classical, a slower part), or with too few beats.
List<Duration>? steadyBeats(List<Duration> beats, Duration songLength) {
  if (beats.length < _fewestBeats) return null;
  final times = [for (final beat in beats) beat.inMicroseconds.toDouble()];
  final numbers = _beatNumbers(times);
  final line = _steadyLine(numbers, times);
  if (line == null) return null;
  final (:start, :period) = line;
  final near = [
    for (var i = 0; i < times.length; i++)
      (times[i] - start - period * numbers[i]).abs() <= _nearSteadyBeat.inMicroseconds,
  ];
  final first = near.indexOf(true);
  final last = near.lastIndexOf(true);
  final steadyCount = last - first + 1;
  if (first < 0 || steadyCount < _leastSteadyShare * times.length) return null;
  final outOfStep = near.sublist(first, last + 1).where((isNear) => !isNear).length;
  if (outOfStep > _mostOutOfStep * steadyCount) return null;
  // What is nearer than half a beat to the start or the end of the song is the same beat.
  final half = period / 2;
  final from = first == 0 ? ((half - start) / period).ceil() : numbers[first].round();
  final to = last == times.length - 1
      ? ((songLength.inMicroseconds - half - start) / period).floor()
      : numbers[last].round();
  return [
    ...beats.sublist(0, first),
    for (var number = from; number <= to; number++)
      Duration(microseconds: (start + period * number).round()),
    ...beats.sublist(last + 1),
  ];
}

/// The steady tempo that most [times] follow: beat number n is at `start + n × period`. Fitted
/// again on the beats near it, so a few wrong beats and a free start or end do not move it.
({double start, double period})? _steadyLine(List<double> numbers, List<double> times) {
  var line = _medianLine(numbers, times);
  for (var round = 0; round < _fitRounds; round++) {
    final kept = [
      for (var i = 0; i < times.length; i++)
        if ((times[i] - line.start - line.period * numbers[i]).abs() <=
            _nearSteadyBeat.inMicroseconds)
          i,
    ];
    if (kept.length < 2) return null;
    line = _straightLine([for (final i in kept) numbers[i]], [for (final i in kept) times[i]]);
  }
  return line.period > 0 ? line : null;
}

/// The number of each beat counted from the first: a hole of two beats skips a number, and a beat
/// found too many shares the number of the one before.
List<double> _beatNumbers(List<double> times) {
  final period = _median([for (var i = 1; i < times.length; i++) times[i] - times[i - 1]]);
  final numbers = [0.0];
  for (var i = 1; i < times.length; i++) {
    numbers.add(numbers.last + ((times[i] - times[i - 1]) / period).round());
  }
  return numbers;
}

/// A line that a few wrong beats do not move: the median tempo between beats half the song apart,
/// and the median start.
({double start, double period}) _medianLine(List<double> numbers, List<double> times) {
  final apart = numbers.length ~/ 2;
  final period = _median([
    for (var i = 0; i + apart < numbers.length; i++)
      (times[i + apart] - times[i]) / (numbers[i + apart] - numbers[i]),
  ]);
  final start = _median([for (var i = 0; i < numbers.length; i++) times[i] - period * numbers[i]]);
  return (start: start, period: period);
}

/// The least-squares line through the beats.
({double start, double period}) _straightLine(List<double> numbers, List<double> times) {
  final n = numbers.length;
  final meanNumber = numbers.reduce((a, b) => a + b) / n;
  final meanTime = times.reduce((a, b) => a + b) / n;
  var spread = 0.0;
  var together = 0.0;
  for (var i = 0; i < n; i++) {
    spread += (numbers[i] - meanNumber) * (numbers[i] - meanNumber);
    together += (numbers[i] - meanNumber) * (times[i] - meanTime);
  }
  final period = together / spread;
  return (start: meanTime - period * meanNumber, period: period);
}

double _median(List<double> values) {
  final sorted = [...values]..sort();
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
}
