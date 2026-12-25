import '../config/tuning.dart';
import 'chord_timeline.dart';
import 'known_progressions.dart';
import 'own_progression.dart' show isSameLoop;
import 'progression_steps.dart';

part 'own_progression_finder.dart';
part 'progression_phrases.dart';

/// Raise it when a change can give a song other names: the stored ones are then worked out again
/// (`library_progressions.dart`). Besides this file, these decide the names:
/// - `progression_steps.dart`, and `chord_quality.dart` (major, minor or neither);
/// - `chord_timeline.dart` (which chords there are, and how many beats each lasts), with the beats from
///   `beat_grid.dart`, `steady_tempo.dart`, `loose_beats.dart` and `smooth_tempo.dart`;
/// - `song_chords_codec.dart` (how the saved chords are read).
///
/// `progression_names_test.dart` fails when one of them gives its made-up songs other names. The known
/// progressions and the numbers in tuning.json need nothing: they are part of `progressionRulesKey`.
const int progressionFinderVersion = 4;

/// A part of the song, from its time [start] to [end].
typedef SongStretch = ({Duration start, Duration end});

/// Chords that come back again and again in a song.
class FoundProgression {
  const FoundProgression({
    required this.steps,
    required this.name,
    required this.share,
    required this.stretches,
    this.isWellKnown = false,
    this.isPhrase = false,
    this.commonLoopId,
  });

  final List<ProgressionStep> steps;

  /// The id of the known progression; null: the loop is none of them, or which one is not sure. One
  /// without a usual name has an id too ([KnownProgression.hasUsualName]).
  final String? name;

  /// It has a usual name, also when it is not sure which.
  final bool isWellKnown;

  /// It comes back with other chords in between. Each of its [stretches] is then one whole round.
  final bool isPhrase;

  /// For one of the user's own: the id of the common loop without a name that it is too. Rules and
  /// filters on that one keep their songs.
  final String? commonLoopId;

  /// What rules and filters go by.
  Iterable<String> get ids => [?name, ?commonLoopId];

  /// The part of the song's time with chords that it covers, 0 to 1.
  final double share;

  /// Where the song plays it, in order.
  final List<SongStretch> stretches;

  /// The same loop, written from another of its steps.
  FoundProgression withSteps(List<ProgressionStep> steps) => FoundProgression(
    steps: steps,
    name: name,
    share: share,
    stretches: stretches,
    isWellKnown: isWellKnown,
    isPhrase: isPhrase,
    commonLoopId: commonLoopId,
  );
}

const int _shortestLoop = 3;
const int _longestLoop = 8;

/// A loop counts only where it goes round at least this often without a break.
const int _minRounds = 2;

/// A stretch of a chain, such as the circle of fifths, has at least this many chords.
const int minChainSteps = 5;

/// A chain is not written from a shorter first chord: that one only leads into it. In whole beats, since
/// a chord of 2 beats is often heard a little shorter.
const int _shortestFirstChordBeats = 2;

/// A shorter loop, or one with a name, wins when it covers nearly as much as the best one: the longer
/// one is then mostly the same loop with a change at the end.
const double _nearlyAsMuch = 0.85;

/// The same loop has other names from other starting chords. When another start is this likely, next to
/// the likeliest one, the loop shows without a name.
const double _aboutAsLikely = 0.7;

/// How far a step's share of a round may be from the known one (12-bar blues).
const double _barsTolerance = 0.07;

/// The progressions of a song, the one that covers most of it first; at most two, and none when they
/// do not cover enough of the song or its key is not known. When there are none, a phrase may show
/// (`progression_phrases.dart`). [known] in the order of preference; the user's own only name what the
/// others leave without a usual name.
List<FoundProgression> findProgressions(
  ChordTimeline timeline, {
  required List<KnownProgression> known,
  required ChordProgressionTuning tuning,
}) {
  final own = known.where((progression) => progression.isOwn).toList();
  final others = known.where((progression) => !progression.isOwn).toList();
  final usual = _progressionsOf(timeline, known: others, tuning: tuning, keepsOutsideKey: false);
  final found = own.isEmpty
      ? usual
      : withOwnProgressions(timeline, found: usual, own: own, others: others, tuning: tuning);
  return found.isEmpty ? _phrasesIn(timeline, known: others, tuning: tuning) : found;
}

/// The loops that repeat often enough to show, but that [findProgressions] leaves out because not all
/// of their chords fit the song's key. Empty when it finds any that do.
List<FoundProgression> progressionsOutsideKey(
  ChordTimeline timeline, {
  required List<KnownProgression> known,
  required ChordProgressionTuning tuning,
}) => findProgressions(timeline, known: known, tuning: tuning).isEmpty
    ? _progressionsOf(
        timeline,
        known: known.where((progression) => !progression.isOwn).toList(),
        tuning: tuning,
        keepsOutsideKey: true,
      )
    : const [];

List<FoundProgression> _progressionsOf(
  ChordTimeline timeline, {
  required List<KnownProgression> known,
  required ChordProgressionTuning tuning,
  required bool keepsOutsideKey,
}) {
  final parts = songStepsOf(timeline, shortestChordBeats: tuning.shortestChordBeats);
  final total = _lengthOf(parts.expand((part) => part));
  if (total == Duration.zero) return const [];
  ({FoundProgression found, List<List<SongStep>> rest})? findIn(
    List<List<SongStep>> parts,
    double minShare,
  ) => _findIn(parts, known, total: total, minShare: minShare, keepsOutsideKey: keepsOutsideKey);
  final main = findIn(parts, tuning.minShare);
  // A verse and a chorus that share the song: neither is enough alone.
  final first = main ?? findIn(parts, tuning.minSecondShare);
  if (first == null) return const [];
  final second = findIn(first.rest, tuning.minSecondShare);
  final together = first.found.share + (second?.found.share ?? 0);
  if (main == null && (second == null || together < tuning.minShareTogether)) return const [];
  return [first.found, ?second?.found]..sort((a, b) => b.share.compareTo(a.share));
}

/// The best progression of [parts], and the parts without it. Null when it covers less than [minShare]
/// of [total].
({FoundProgression found, List<List<SongStep>> rest})? _findIn(
  List<List<SongStep>> parts,
  List<KnownProgression> known, {
  required Duration total,
  required double minShare,
  required bool keepsOutsideKey,
}) {
  final best = _bestOf(parts, known, minLength: total * minShare);
  final shown = best?.shown ?? (keepsOutsideKey ? best?.asHeard : null);
  if (best == null || shown == null) return null;
  final share = best.length.inMicroseconds / total.inMicroseconds;
  if (share < minShare) return null;
  return (
    found: FoundProgression(
      steps: shown.steps,
      name: shown.name,
      share: share,
      isWellKnown: shown.isKnown,
      stretches: _stretchesOf(
        parts,
        best.runs,
        first: best.isChain ? null : best.stepOf(shown.steps),
      ),
    ),
    rest: _without(parts, best.runs),
  );
}

/// [first]: the step of the loop that it is written from. Null for a chain: it can begin at any step, so
/// a stretch starts where it is heard.
List<SongStretch> _stretchesOf(
  List<List<SongStep>> parts,
  List<_Run> runs, {
  required int? first,
}) => [
  for (final run in runs)
    (
      start: parts[run.part][first == null ? run.from : _startOf(run, first)].start,
      end: parts[run.part][run.end - 1].end,
    ),
];

/// The last chords of another loop can fit this one, up to the wrong chord that a run may have. It then
/// begins after that one, where this loop comes from its [first] step.
int _startOf(_Run run, int first) {
  final again = run.again;
  final count = run.lengths.length;
  final isPickup = again != null && again.place % count == first && run.loopStart % count != first;
  return isPickup ? again.step : run.from;
}

Duration _lengthOf(Iterable<SongStep> steps) =>
    steps.fold(Duration.zero, (sum, step) => sum + step.length);

/// One stretch of the song that follows a loop: in [part] from step [from] up to [end].
typedef _Run = ({
  int part,
  int from,
  int end,
  int loopStart,
  int loopEnd,
  int matched,
  Duration length,
  List<Duration> lengths,

  /// The step of the loop to write a chain from: [loopStart], or the next one that is heard when that
  /// chord is shorter than [_shortestFirstChordBeats].
  int chainStart,

  /// Where it goes on after a mistake in its first round.
  ({int step, int place})? again,
});

/// A step that may be major or minor is written as in the scale.
List<ProgressionStep> _asSteps(List<KnownStep> loop) => [
  for (final (:semitones, :isMinor) in loop)
    (semitones: semitones, isMinor: isMinor ?? isMinorInScale(semitones)),
];

bool _isStep(ProgressionStep heard, KnownStep wanted) =>
    heard.semitones == wanted.semitones &&
    (wanted.isMinor == null || heard.isMinor == wanted.isMinor);

/// A loop laid over the song.
class _Cover {
  _Cover(this.loop, this.runs, this._known)
    : length = runs.fold(Duration.zero, (sum, run) => sum + run.length);

  final List<KnownStep> loop;
  final List<_Run> runs;
  final List<KnownProgression> _known;
  final Duration length;

  /// It has a usual name, also when it is not sure which.
  bool get isKnown => shown?.isKnown ?? false;

  late final KnownProgression? _chain = _known
      .where(
        (progression) =>
            progression.hasUsualName && progression.isChain && identical(progression.steps, loop),
      )
      .firstOrNull;

  bool get isChain => _chain != null;

  /// Null: not a loop to show, because it has no name and does not fit the key. Often the key is wrong
  /// then, and so are the numbers.
  late final ({List<ProgressionStep> steps, String? name, bool isKnown})? shown = _shown();

  /// The loop without a name, also when it does not fit the key.
  ({List<ProgressionStep> steps, String? name, bool isKnown}) get asHeard =>
      (steps: _stepsFrom(0), name: null, isKnown: false);

  ({List<ProgressionStep> steps, String? name, bool isKnown})? _shown() {
    final count = loop.length;
    final withName = _known.where((progression) => progression.hasUsualName);
    if (_chain case final chain?) {
      final start = (runs.firstOrNull?.chainStart ?? 0) % count;
      return (steps: _stepsFrom(start), name: chain.name, isKnown: true);
    }
    final starts = _startTimes();
    final names = {
      for (var start = 0; start < count; start++)
        start: withName.where((progression) => _isAt(progression, start)).firstOrNull?.name,
    };
    final named = [
      for (final progression in withName)
        for (var start = 0; start < count; start++)
          if (_isAt(progression, start)) start,
    ];
    if (named.isEmpty && !loop.every(_fitsKey)) return null;
    int likeliest(Iterable<int> steps) =>
        steps.reduce((best, step) => starts[step] > starts[best] ? step : best);
    final all = Iterable<int>.generate(count);
    if (named.isEmpty) {
      // Not known, so that such a short loop never wins against one with a name that it is part of.
      return (steps: _stepsFrom(likeliest(all)), name: _idWithoutName, isKnown: false);
    }
    final best = likeliest(named);
    final isUnsure = named.any(
      (step) => names[step] != names[best] && starts[step] >= starts[best] * _aboutAsLikely,
    );
    return isUnsure
        ? (steps: _stepsFrom(likeliest(all)), name: null, isKnown: true)
        : (steps: _stepsFrom(best), name: names[best], isKnown: true);
  }

  /// The id of the common loop without a usual name that this is, from any of its steps.
  String? get _idWithoutName => _known
      .where(
        (progression) =>
            !progression.hasUsualName &&
            Iterable<int>.generate(loop.length).any((start) => _isAt(progression, start)),
      )
      .firstOrNull
      ?.name;

  List<ProgressionStep> _stepsFrom(int start) =>
      _asSteps([...loop.skip(start), ...loop.take(start)]);

  /// The step of [loop] that [shown] begins with.
  int stepOf(List<ProgressionStep> shown) =>
      Iterable<int>.generate(loop.length).firstWhere((start) {
        final steps = _stepsFrom(start);
        return Iterable<int>.generate(loop.length).every((i) => steps[i] == shown[i]);
      }, orElse: () => 0);

  /// For each step of the loop, how much of the song can go round from it. Only where the loop begins
  /// anew: a run that goes on after a few wrong chords says nothing about its start. A song's first
  /// wrong chords can stand for the loop's first ones, and the last chord before the loop can fit it by
  /// chance; then more than one step is possible.
  List<Duration> _startTimes() {
    final count = loop.length;
    final starts = List.filled(count, Duration.zero);
    for (final (index, run) in runs.indexed) {
      final isFirst = index == 0 || runs[index - 1].part != run.part;
      final stepsBefore = run.from - (isFirst ? 0 : runs[index - 1].end);
      final stepsOver = (run.loopEnd - run.loopStart) % count;
      final possible = <int>{
        if (isFirst || stepsBefore >= count) run.loopStart,
        if (isFirst && stepsOver > 0 && stepsBefore < count) run.loopStart - stepsBefore,
        if (stepsBefore >= count)
          for (var i = 1; i <= stepsOver; i++) run.loopStart + i,
      };
      for (final start in possible) {
        starts[start % count] += run.length;
      }
    }
    return starts;
  }

  /// 3 is major too: it leads to 6, the first note of the minor key.
  static bool _fitsKey(KnownStep step) =>
      majorScale.contains(step.semitones) &&
      (step.isMinor == null ||
          step.isMinor == isMinorInScale(step.semitones) ||
          step.semitones == 4);

  bool _isAt(KnownProgression progression, int start) {
    final count = loop.length;
    if (progression.isChain || progression.steps.length != count) return false;
    for (var i = 0; i < count; i++) {
      final step = loop[(start + i) % count];
      final wanted = progression.steps[i];
      if (step.semitones != wanted.semitones) return false;
      if (wanted.isMinor != null && step.isMinor != wanted.isMinor) return false;
    }
    final bars = progression.bars;
    return bars == null || _hasBars(bars, start);
  }

  bool _hasBars(List<int> bars, int start) {
    final count = loop.length;
    final round = bars.reduce((a, b) => a + b);
    for (var i = 0; i < count; i++) {
      final length = runs.fold(Duration.zero, (sum, run) => sum + run.lengths[(start + i) % count]);
      final share = length.inMicroseconds / this.length.inMicroseconds;
      if ((share - bars[i] / round).abs() > _barsTolerance) return false;
    }
    return true;
  }
}

/// The loop to show for [parts]. A chain only where no loop with a name lasts [minLength]: stretches of
/// the circle of fifths are in many loops.
_Cover? _bestOf(
  List<List<SongStep>> parts,
  List<KnownProgression> known, {
  required Duration minLength,
}) {
  bool isEnough(_Cover? cover) => cover != null && cover.isKnown && cover.length >= minLength;
  final loops = [
    for (final loop in _loopsIn(parts))
      _coverOf(parts, loop, known, minSteps: loop.length * _minRounds),
  ];
  final loop = _pick(loops);
  if (isEnough(loop)) return loop;
  // A loop that changes its ending every second time never goes round twice unchanged.
  final changing = [
    for (final progression in known)
      if (progression.hasUsualName && !progression.isChain)
        _coverOf(
          parts,
          progression.steps,
          known,
          minSteps: progression.steps.length * _minRounds,
          roundsPerMistake: 2,
        ),
  ];
  final named = _pick([?loop, ...changing]);
  if (isEnough(named)) return named;
  final chains = [
    for (final progression in known)
      if (progression.hasUsualName && progression.isChain)
        _coverOf(parts, progression.steps, known, minSteps: minChainSteps, isChain: true),
  ];
  return _pick([?named, ...chains]);
}

_Cover? _pick(List<_Cover> covers) {
  if (covers.isEmpty) return null;
  final most = covers.map((cover) => cover.length).reduce((a, b) => a > b ? a : b);
  final good = covers.where((cover) => cover.length >= most * _nearlyAsMuch).toList()
    ..sort((a, b) {
      if (a.isKnown != b.isKnown) return a.isKnown ? -1 : 1;
      final bySteps = a.loop.length.compareTo(b.loop.length);
      return bySteps != 0 ? bySteps : b.length.compareTo(a.length);
    });
  return good.first;
}

/// Every loop that goes round [_minRounds] times somewhere, each with one starting point only.
List<List<KnownStep>> _loopsIn(List<List<SongStep>> parts) {
  final loops = <String, List<KnownStep>>{};
  for (final part in parts) {
    for (var count = _shortestLoop; count <= _longestLoop; count++) {
      for (var from = 0; from + count * _minRounds <= part.length; from++) {
        final repeats = Iterable<int>.generate(
          count * (_minRounds - 1),
        ).every((i) => part[from + i].step == part[from + i + count].step);
        if (!repeats) continue;
        final loop = [for (var i = 0; i < count; i++) part[from + i].step];
        if (_isShorterLoop(loop)) continue;
        final keys = [
          for (var start = 0; start < count; start++)
            [for (var i = 0; i < count; i++) _keyOf(loop[(start + i) % count])].join(),
        ]..sort();
        loops.putIfAbsent(
          keys.first,
          () => [for (final step in loop) (semitones: step.semitones, isMinor: step.isMinor)],
        );
      }
    }
  }
  return loops.values.toList();
}

/// One letter for each step.
String _keyOf(ProgressionStep step) =>
    String.fromCharCode('a'.codeUnitAt(0) + step.semitones * 2 + (step.isMinor ? 1 : 0));

/// 8 steps that are 4 steps twice.
bool _isShorterLoop(List<ProgressionStep> loop) {
  for (var count = 2; count <= loop.length ~/ 2; count++) {
    if (loop.length % count != 0) continue;
    if (Iterable<int>.generate(loop.length - count).every((i) => loop[i] == loop[i + count])) {
      return true;
    }
  }
  return false;
}

_Cover _coverOf(
  List<List<SongStep>> parts,
  List<KnownStep> loop,
  List<KnownProgression> known, {
  required int minSteps,
  bool isChain = false,
  int roundsPerMistake = 1,
}) {
  final runs = <_Run>[];
  for (final (partIndex, part) in parts.indexed) {
    var from = 0;
    while (from < part.length) {
      _Run? best;
      for (var start = 0; start < loop.length; start++) {
        final run = _follow(part, partIndex, from, loop, start, roundsPerMistake);
        if (run != null && (best == null || run.matched > best.matched)) best = run;
      }
      if (best != null && best.matched >= minSteps) {
        runs.add(best);
        from = best.end;
      } else {
        from++;
      }
    }
  }
  // A few stretches of a chain are in many songs: they must come back as often as a loop.
  final matched = runs.fold(0, (sum, run) => sum + run.matched);
  return _Cover(loop, isChain && matched < loop.length * _minRounds ? const [] : runs, known);
}

/// Follows [loop] from its step [start] through the song for as long as it goes. One chord in
/// [roundsPerMistake] rounds may be wrong, missing or too many; its time is not counted. Null: not even the first chord fits.
_Run? _follow(
  List<SongStep> part,
  int partIndex,
  int from,
  List<KnownStep> loop,
  int start,
  int roundsPerMistake,
) {
  final count = loop.length;
  bool fits(int step, int place) =>
      step < part.length && _isStep(part[step].step, loop[place % count]);

  /// Back in the loop, and not by chance.
  bool goesOn(int step, int place) =>
      fits(step, place) && (step + 1 >= part.length || fits(step + 1, place + 1));

  if (!fits(from, start)) return null;
  final lengths = List.filled(count, Duration.zero);
  var place = start;
  var step = from;
  var matched = 0;
  var end = from;
  var loopEnd = start;
  var sinceMistake = count * roundsPerMistake;
  var firstChordBeats = 0.0;
  int? secondPlace;
  ({int step, int place})? again;
  while (step < part.length) {
    if (fits(step, place)) {
      lengths[place % count] += part[step].length;
      matched++;
      if (matched == 1) firstChordBeats = part[step].beats;
      if (matched == 2) secondPlace = place;
      sinceMistake++;
      step++;
      place++;
      end = step;
      loopEnd = place;
      continue;
    }
    // The same root, once major and once minor, is one chord of the loop.
    if (step > from && end == step && part[step].step.semitones == part[step - 1].step.semitones) {
      lengths[(place - 1) % count] += part[step].length;
      if (matched == 1) firstChordBeats += part[step].beats;
      step++;
      end = step;
      continue;
    }
    if (sinceMistake < count * roundsPerMistake - 1) break;
    if (goesOn(step + 1, place + 1)) {
      step++;
      place++;
    } else if (goesOn(step + 1, place)) {
      step++;
    } else if (goesOn(step, place + 1)) {
      place++;
    } else {
      break;
    }
    sinceMistake = 0;
    if (matched < count) again = (step: step, place: place);
  }
  return (
    part: partIndex,
    from: from,
    end: end,
    loopStart: start,
    loopEnd: loopEnd,
    matched: matched,
    length: lengths.fold(Duration.zero, (sum, length) => sum + length),
    lengths: lengths,
    chainStart: firstChordBeats.round() < _shortestFirstChordBeats ? secondPlace ?? start : start,
    again: again,
  );
}

/// [parts] cut where [runs] were.
List<List<SongStep>> _without(List<List<SongStep>> parts, List<_Run> runs) {
  final rest = <List<SongStep>>[];
  for (final (index, part) in parts.indexed) {
    var from = 0;
    for (final run in runs.where((run) => run.part == index)) {
      rest.add(part.sublist(from, run.from));
      from = run.end;
    }
    rest.add(part.sublist(from));
  }
  return rest;
}
