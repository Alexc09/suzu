import 'dart:math';

import 'smooth_tempo.dart';
import 'steady_tempo.dart';

/// Without beats from the analysis: 100 a minute.
const Duration _fallbackBeat = Duration(milliseconds: 600);

/// Beats closer together than this (300 a minute) are a mistake of the analysis.
const Duration _shortestBeat = Duration(milliseconds: 200);

/// Beats further apart than this (30 a minute) have others missing between them.
const Duration _longestBeat = Duration(seconds: 2);

/// A gap further than this share from the tempo around it is out of step.
const double _outOfStep = 0.1;

/// The beats on each side whose gaps give the tempo around a gap.
const int _tempoReach = 16;

/// Gaps out of step in a row that can still be one lost or extra beat.
const int _longestSlip = 16;

/// How near to a whole number of beats a slip must last.
const double _slipFit = 0.1;

/// The gaps before and after a slip whose tempo must be the same, and how near.
const int _steadyGaps = 8;
const double _sameTempo = 0.03;

/// [beats] without doubles, slips and holes, and carried on to both ends of the song: the start of
/// every beat, then the end of the song. A song in one steady tempo gets that tempo ([steadyBeats]),
/// so every bar of the table takes the same time; any other song gets the tempo of the beats around
/// each beat ([smoothBeats]), so its beats are even too and still follow the music.
List<Duration> beatGrid(List<Duration> beats, Duration songLength) {
  final sorted = <Duration>[];
  for (final beat in [...beats]..sort()) {
    if (beat < Duration.zero || beat >= songLength) continue;
    if (sorted.isEmpty || beat - sorted.last >= _shortestBeat) sorted.add(beat);
  }
  final found = _mendSlips(sorted);
  final marks = steadyBeats(found, songLength) ?? smoothBeats(found);
  final gaps = [
    for (var i = 1; i < marks.length; i++)
      if (marks[i] - marks[i - 1] <= _longestBeat)
        (marks[i] - marks[i - 1]).inMicroseconds.toDouble(),
  ];
  final grid = [Duration.zero];
  final ends = [...marks, songLength];
  for (var k = 0; k < ends.length; k++) {
    final mark = ends[k];
    // Evenly filled up to the next known time, in the tempo there; what is nearer than half a beat
    // is the same beat.
    final from = grid.last;
    final period = _periodNear(gaps, k - 1);
    final steps = ((mark - from).inMicroseconds / period).round();
    if (steps == 0) {
      if (mark == songLength && grid.length > 1) grid.last = mark;
      if (mark == songLength && grid.length == 1) grid.add(mark);
      continue;
    }
    for (var step = 1; step <= steps; step++) {
      grid.add(from + (mark - from) * (step / steps));
    }
  }
  return grid;
}

/// The beat length around gap [at] of [gaps] (the median of those near it), so that a hole in a
/// slower part is filled with slower beats.
double _periodNear(List<double> gaps, int at) {
  if (gaps.isEmpty) return _fallbackBeat.inMicroseconds.toDouble();
  final middle = at.clamp(0, gaps.length - 1);
  final from = max(0, middle - _tempoReach);
  return _median(gaps.sublist(from, min(gaps.length, from + 2 * _tempoReach + 1)));
}

/// The beat tracker can lose a beat for a few beats, or find one too many: there the gaps are about
/// 1/n longer (or shorter) than the tempo around them, and the beats after go on in step with the
/// ones before. Such a stretch gets as many even beats as fit the tempo. Changes of tempo stay.
List<Duration> _mendSlips(List<Duration> beats) {
  if (beats.length < 3) return beats;
  final gaps = [
    for (var i = 1; i < beats.length; i++) (beats[i] - beats[i - 1]).inMicroseconds.toDouble(),
  ];
  final out = [beats.first];
  var i = 0;
  while (i < gaps.length) {
    final period = _median(
      gaps.sublist(max(0, i - _tempoReach), min(gaps.length, i + _tempoReach + 1)),
    );
    bool isOutOfStep(int gap) => (gaps[gap] - period).abs() > _outOfStep * period;
    if (!isOutOfStep(i)) {
      out.add(beats[i + 1]);
      i++;
      continue;
    }
    var end = i;
    while (end < gaps.length && isOutOfStep(end) && end - i < _longestSlip) {
      end++;
    }
    final span = beats[end] - beats[i];
    final fits = span.inMicroseconds / period;
    final count = fits.round();
    // The tempo must be known on both sides: the same before and after.
    final isSlip =
        i >= _steadyGaps &&
        end < gaps.length &&
        count >= 1 &&
        count != end - i &&
        (fits - count).abs() < _slipFit &&
        (_median(gaps.sublist(i - _steadyGaps, i)) -
                    _median(gaps.sublist(end, min(gaps.length, end + _steadyGaps))))
                .abs() <
            _sameTempo * period;
    if (isSlip) {
      for (var step = 1; step <= count; step++) {
        out.add(beats[i] + span * (step / count));
      }
    } else {
      out.addAll(beats.sublist(i + 1, end + 1));
    }
    i = end;
  }
  return out;
}

double _median(List<double> values) {
  final sorted = [...values]..sort();
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
}
