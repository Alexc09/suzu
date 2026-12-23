import 'dart:math';

import 'package:collection/collection.dart';

import 'loose_beats.dart';
import 'smooth_tempo.dart';

/// A heard beat further than this from the steady beats is out of step with them.
const Duration _nearSteadyBeat = Duration(milliseconds: 40);

/// This many beats in a row on the line are the song keeping its tempo. Fewer can be by chance: beats
/// that slide past the line are near it for a few beats too.
const int _shortestRun = 8;

/// The tracker goes over to the off-beats, and back, within this many beats. A band that slides half a
/// beat away from the line needs longer.
const int _longestSwitch = 8;

/// The share of heard beats in the steady part that may be a little out of step: a few beats the
/// tracker placed badly. More is a band playing freely around its tempo.
const double _mostOutOfStep = 0.02;

/// The beats are looked at in groups of this many. When half the groups are further than this from the
/// line, the tempo drifts around it, as with a live band. Songs in one tempo have 1 to 4 ms. A tracker
/// that is a little late for some bars and early for the next is not drift: that evens out in a group.
const int _driftBeats = 48;
const Duration _mostDrift = Duration(milliseconds: 8);

/// Where the music leaves the line, the last beats still near it are already on their way: the steady
/// part ends with a beat as near as this.
const Duration _onSteadyBeat = Duration(milliseconds: 15);

/// The share of the steady part that must be in runs on the line at the least.
const double _leastInRuns = 0.8;

/// The share of the heard beats that the steady part must hold at the least.
const double _leastSteadyShare = 0.5;

/// With fewer heard beats than this the tempo is not known well enough.
const int _fewestBeats = 16;

/// The line is first fitted to this many beats, at this many places of the song.
const int _seedBeats = 24;
const int _seedPlaces = 12;

/// The rounds that fit the line again on the beats near it.
const int _fitRounds = 3;

/// Beat number n is at `start + n × period`, in microseconds.
typedef _Line = ({double start, double period});

/// The beats from index [first] to [last].
typedef _Run = ({int first, int last});

/// [beats] (sorted, without doubles) with one tempo and one start for the song, when it keeps one
/// tempo: from its first to its last beat. The line is carried on through beats off it that are a
/// mistake of the tracker; from where the music itself leaves the tempo at the start or the end
/// ([isMusicOffTheLine]), the beats follow what was heard ([smoothBeats]). Null when most of the song
/// has no such tempo (live music, classical, a slower part in the middle), or with too few beats.
List<Duration>? steadyBeats(List<Duration> beats, Duration songLength) {
  if (beats.length < _fewestBeats) return null;
  final times = [for (final beat in beats) beat.inMicroseconds.toDouble()];
  final line = _steadyLine(times);
  if (line == null) return null;
  final part = _steadyPart(times, line);
  if (part == null) return null;
  final (:start, :period) = line;
  // What is nearer than half a beat to the start or the end of the song is the same beat.
  final half = period / 2;
  final from = part.first == 0
      ? ((half - start) / period).ceil()
      : _numberOf(times[part.first], line);
  final to = part.last == times.length - 1
      ? ((songLength.inMicroseconds - half - start) / period).floor()
      : _numberOf(times[part.last], line);
  final smooth = smoothBeats(beats);
  return [
    ...smooth.sublist(0, part.first),
    for (var number = from; number <= to; number++)
      Duration(microseconds: (start + period * number).round()),
    ...smooth.sublist(part.last + 1),
  ];
}

/// The beats that get the line: the longest run on it, and on to both sides as long as only mistakes
/// of the tracker lie between it and the next run or the end of the song. Null when that is too
/// little of the song, or when too many beats in it are out of step.
_Run? _steadyPart(List<double> times, _Line line) {
  final runs = _runsOnLine(times, line);
  if (runs.isEmpty) return null;
  bool isMusic(int first, int last, {bool isStart = false, bool isEnd = false}) =>
      isMusicOffTheLine(
        times,
        first: first,
        last: last,
        start: line.start,
        period: line.period,
        isStart: isStart,
        isEnd: isEnd,
      );
  var from = 0;
  for (var i = 1; i < runs.length; i++) {
    if (_lengthOf(runs[i]) > _lengthOf(runs[from])) from = i;
  }
  var to = from;
  while (from > 0 && !isMusic(runs[from - 1].last + 1, runs[from].first - 1)) {
    from--;
  }
  while (to + 1 < runs.length && !isMusic(runs[to].last + 1, runs[to + 1].first - 1)) {
    to++;
  }
  final joined = runs.sublist(from, to + 1);
  final first = joined.first.first;
  final last = joined.last.last;
  final steadyCount = last - first + 1;
  if (joined.map(_lengthOf).sum < _leastInRuns * steadyCount) return null;
  final halves = _halfBeatsOf(line);
  bool isOn(int i) => _offsetOf(times[i], halves).abs() <= _onSteadyBeat.inMicroseconds;
  final steady = [
    for (var i = first; i <= last; i++)
      if (isOn(i)) i,
  ];
  var part = (first: 0, last: times.length - 1);
  if (first > 0 && isMusic(0, first - 1, isStart: true)) {
    part = (first: steady.firstOrNull ?? first, last: part.last);
  }
  if (last < times.length - 1 && isMusic(last + 1, times.length - 1, isEnd: true)) {
    part = (first: part.first, last: steady.lastOrNull ?? last);
  }
  final loose = [
    (first: part.first, last: first - 1),
    for (var i = 1; i < joined.length; i++)
      (first: joined[i - 1].last + 1, last: joined[i].first - 1),
    (first: last + 1, last: part.last),
  ];
  final outOfStep = [for (final stretch in loose) _outOfStepIn(stretch, times, line)].sum;
  if (outOfStep > _mostOutOfStep * steadyCount) return null;
  if (_driftOf(times.sublist(first, last + 1), line) > _mostDrift.inMicroseconds) return null;
  return _lengthOf(part) < _leastSteadyShare * times.length ? null : part;
}

/// How many beats of [stretch] are a little out of step. Beats that go far off the line and come back
/// to it are the tracker's mistake, not free playing.
int _outOfStepIn(_Run stretch, List<double> times, _Line line) {
  final offsets = [
    for (var i = stretch.first; i <= stretch.last; i++) _offsetOf(times[i], line).abs(),
  ];
  if (offsets.any((offset) => offset > line.period * farOffShare)) return 0;
  return offsets.where((offset) => offset > _nearSteadyBeat.inMicroseconds).length;
}

int _lengthOf(_Run run) => run.last - run.first + 1;

int _numberOf(double time, _Line line) => ((time - line.start) / line.period).round();

/// How far [time] is from the nearest beat of [line].
double _offsetOf(double time, _Line line) =>
    time - line.start - line.period * _numberOf(time, line);

/// How far the groups of [_driftBeats] of [times] are from [line], by their beats that are near it or
/// half a beat after it.
double _driftOf(List<double> times, _Line line) {
  final halves = _halfBeatsOf(line);
  final offsets = [
    for (final time in times)
      if (_offsetOf(time, halves) case final offset
          when offset.abs() <= _nearSteadyBeat.inMicroseconds)
        offset,
  ];
  return _median([
    for (var i = 0; i == 0 || i + _driftBeats <= offsets.length; i += _driftBeats)
      offsets.sublist(i, min(offsets.length, i + _driftBeats)).average.abs(),
  ]);
}

/// The runs of heard beats that keep the tempo of [line], in order: those on its beats, and those on
/// its off-beats when the tracker switched to them ([_longestSwitch]).
List<_Run> _runsOnLine(List<double> times, _Line line) {
  final onBeat = _runsAt(times, line).toSet();
  final runs = [...onBeat, ..._runsAt(times, _offBeatsOf(line))]
    ..sort((a, b) => a.first.compareTo(b.first));
  bool isQuick(int next) =>
      next == 0 ||
      next == runs.length ||
      runs[next].first - runs[next - 1].last - 1 <= _longestSwitch;
  return [
    for (final (i, run) in runs.indexed)
      if (onBeat.contains(run) || (isQuick(i) && isQuick(i + 1))) run,
  ];
}

/// [line] half a beat later.
_Line _offBeatsOf(_Line line) => (start: line.start + line.period / 2, period: line.period);

/// The beats of [line] and the half beats between them.
_Line _halfBeatsOf(_Line line) => (start: line.start, period: line.period / 2);

/// The runs of at least [_shortestRun] heard beats that are near [line], one for each of its beats.
List<_Run> _runsAt(List<double> times, _Line line) {
  final runs = <_Run>[];
  int? first;
  for (var i = 0; i <= times.length; i++) {
    final isNear =
        i < times.length && _offsetOf(times[i], line).abs() <= _nearSteadyBeat.inMicroseconds;
    final goesOn =
        isNear && first != null && _numberOf(times[i], line) == _numberOf(times[i - 1], line) + 1;
    if (goesOn) continue;
    if (first != null && i - first >= _shortestRun) runs.add((first: first, last: i - 1));
    first = isNear ? i : null;
  }
  return runs;
}

/// The steady tempo that most [times] follow. It is fitted at several places of the song and the
/// best one counts, so that wrong beats at one of them do not matter.
_Line? _steadyLine(List<double> times) {
  _Line? best;
  var mostInRuns = 0;
  final lastSeed = max(0, times.length - _seedBeats);
  for (var place = 0; place < _seedPlaces; place++) {
    final line = _lineFrom(times, lastSeed * place ~/ (_seedPlaces - 1));
    if (line == null) continue;
    final inRuns = _runsOnLine(times, line).map(_lengthOf).sum;
    if (inRuns > mostInRuns) {
      best = line;
      mostInRuns = inRuns;
    }
  }
  if (best == null) return null;
  // The beats are where the tracker found most of them.
  final offBeat = _offBeatsOf(best);
  int beatsOn(_Line line) => _runsAt(times, line).map(_lengthOf).sum;
  return beatsOn(offBeat) > beatsOn(best) ? offBeat : best;
}

/// The line through the beats from [seed] on, then through twice as many around them, until it holds
/// the whole song: a line through few beats is not exact enough to number the beats far from it.
_Line? _lineFrom(List<double> times, int seed) {
  var from = seed;
  var to = min(times.length, seed + _seedBeats);
  final period = _median([for (var i = from + 1; i < to; i++) times[i] - times[i - 1]]);
  _Line? line = (
    start: _median([for (var i = from; i < to; i++) times[i] - period * (i - from)]),
    period: period,
  );
  while (true) {
    for (var round = 0; round < _fitRounds; round++) {
      line = _fittedAgain(times.sublist(from, to), line!);
      if (line == null) return null;
    }
    if (from == 0 && to == times.length) return line;
    final reach = (to - from) ~/ 2;
    from = max(0, from - reach);
    to = min(times.length, to + reach);
  }
}

/// [line] fitted to those of [times] that are near it; null when it can't be.
_Line? _fittedAgain(List<double> times, _Line line) {
  final near = [
    for (final time in times)
      if (_offsetOf(time, line).abs() <= _nearSteadyBeat.inMicroseconds) time,
  ];
  final numbers = [for (final time in near) _numberOf(time, line).toDouble()];
  if (numbers.isEmpty || numbers.first == numbers.last) return null;
  final fitted = _straightLine(numbers, near);
  return fitted.period > 0 ? fitted : null;
}

/// The least-squares line through the beats.
_Line _straightLine(List<double> numbers, List<double> times) {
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
