/// Beats further from the line than this share of a beat are far off it. A band that plays a little
/// freely does not get there and back.
const double farOffShare = 0.25;

/// Regular beats in another tempo for this many beats of the song (eight bars of four) are another
/// tempo of the music. Fewer are most often the beat tracker, which falls into a tempo of its own
/// where it hears no clear beat, as in an intro or a fade-out.
const double _shortestOtherTempo = 32;

/// How near the gaps of regular beats are to each other, and how far their tempo is from the song's
/// at the least to be another one.
const double _regularShare = 0.06;

/// The share of the gaps of another tempo that must be regular.
const double _leastRegular = 0.9;

/// The tracker does not wander for longer than this many beats of the song.
const double _longestMistake = 64;

/// Beats further than this share of a beat from the line are between two beats of it: the tracker
/// took the off-beats. When this share of the beats are, it did, however long.
const double _offBeatShare = 0.4;
const double _mostOffBeat = 0.8;

/// Beats that leave the line for longer than this many beats but never get far off it: the music
/// slowly gets faster or slower.
const double _shortestDrift = 16;

/// Slowing down: at least this many gaps that grow, together by this share of a beat at the least,
/// and no step from one gap to the next is more than this share of the whole (that is a jump). By this
/// share of a beat they may shrink in between, as the beats are not heard exactly.
const int _fewestGrowingGaps = 4;
const double _leastSlowing = 0.08;
const double _largestStepShare = 0.6;
const double _growthNoise = 0.02;

/// Half the gaps differ from the one before by more than this share of a beat: played freely. The
/// tracker's own mistakes go smoothly.
const double _freeStep = 0.06;

/// Whether the heard beats [first] to [last] of [times], which are off the steady line of the song
/// (beat n at [start] + n × [period]), are what the music does there: another tempo, slowing down,
/// drifting or free playing. If not, the tracker made a mistake and the song keeps its tempo.
///
/// [isStart] and [isEnd]: no steady beats come before or after them. Where the line goes on after
/// them, free playing would not have come back to it. Beats too few to tell count as a mistake: even
/// beats over a few free ones are hardly noticed, uneven ones in a steady song are.
bool isMusicOffTheLine(
  List<double> times, {
  required int first,
  required int last,
  required double start,
  required double period,
  required bool isStart,
  required bool isEnd,
}) {
  if (last < first) return false;
  // With the gaps to the steady beats beside them, as shares of a beat.
  final from = isStart ? first : first - 1;
  final to = isEnd ? last : last + 1;
  final gaps = [for (var i = from; i < to; i++) (times[i + 1] - times[i]) / period];
  if (!isStart && _isSlowingDown(gaps)) return true;
  if ((isStart || isEnd) && _isPlayedFreely(gaps)) return true;
  if (_hasOtherTempo(gaps)) return true;

  final offsets = [
    for (var i = first; i <= last; i++)
      ((times[i] - start) / period - ((times[i] - start) / period).round()).abs(),
  ];
  final offBeats = offsets.where((offset) => offset > _offBeatShare).length;
  if (offBeats > _mostOffBeat * offsets.length) return false;
  final beats = gaps.fold(0.0, (sum, gap) => sum + gap);
  final isDrift = beats > _shortestDrift && offsets.every((offset) => offset < farOffShare);
  return isDrift || beats > _longestMistake;
}

/// [gaps] in order from the steady beats on. The means of three gaps show it, as each beat is heard a
/// little early or late.
bool _isSlowingDown(List<double> gaps) {
  if (gaps.length < _fewestGrowingGaps) return false;
  final all = [1.0, ...gaps];
  final means = [for (var i = 2; i < all.length; i++) (all[i - 2] + all[i - 1] + all[i]) / 3];
  final slowing = means.last - 1;
  if (slowing < _leastSlowing) return false;
  for (var i = 1; i < means.length; i++) {
    if (means[i] - means[i - 1] < -_growthNoise) return false;
  }
  for (var i = 1; i < all.length; i++) {
    if (all[i] - all[i - 1] > _largestStepShare * (gaps.last - 1)) return false;
  }
  return true;
}

bool _isPlayedFreely(List<double> gaps) {
  if (gaps.length < _fewestGrowingGaps) return false;
  final steps = [for (var i = 1; i < gaps.length; i++) (gaps[i] - gaps[i - 1]).abs()]..sort();
  return steps[steps.length ~/ 2] > _freeStep;
}

/// Whether a stretch of [_shortestOtherTempo] in [gaps] has one tempo that is not the song's. A few
/// badly placed beats in it do not matter.
bool _hasOtherTempo(List<double> gaps) {
  var beats = 0.0;
  var from = 0;
  for (var to = 0; to < gaps.length; to++) {
    beats += gaps[to];
    while (beats - gaps[from] >= _shortestOtherTempo) {
      beats -= gaps[from++];
    }
    if (beats < _shortestOtherTempo) continue;
    final stretch = gaps.sublist(from, to + 1)..sort();
    final tempo = stretch[stretch.length ~/ 2];
    if ((tempo - 1).abs() <= _regularShare) continue;
    final regular = stretch.where((gap) => (gap - tempo).abs() <= _regularShare).length;
    if (regular >= _leastRegular * stretch.length) return true;
  }
  return false;
}
