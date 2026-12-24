part of 'progression_finder.dart';

/// [found] with the user's [own] progressions in it. One with a usual name always stays, and an own one is
/// looked for in what is left of the song. It takes the place of a loop without a usual name, unless
/// that one covers clearly more of the song. Its chords need not fit the key: the user asked for them.
List<FoundProgression> withOwnProgressions(
  ChordTimeline timeline, {
  required List<FoundProgression> found,
  required List<KnownProgression> own,
  required List<KnownProgression> others,
  required ChordProgressionTuning tuning,
}) {
  final parts = songStepsOf(timeline, shortestChordBeats: tuning.shortestChordBeats);
  final total = _lengthOf(parts.expand((part) => part));
  if (total == Duration.zero) return found;
  final kept = found.where((progression) => progression.isWellKnown).toList();
  final unnamed = found.where((progression) => !progression.isWellKnown).toList();
  var rest = _outside(parts, kept.expand((progression) => progression.stretches));

  final mine = <FoundProgression>[];
  while (kept.length + mine.length < _mostProgressions) {
    final best =
        [
              for (final progression in own)
                if (!mine.any((other) => other.name == progression.name))
                  ?_ownIn(rest, progression, others, total: total),
            ]
            .where((candidate) {
              final isCoveredWell = unnamed.every(
                (loop) =>
                    !_overlap(loop.stretches, candidate.stretches) ||
                    candidate.share >= loop.share * _nearlyAsMuch,
              );
              return candidate.share >= tuning.minSecondShare && isCoveredWell;
            })
            .fold<FoundProgression?>(
              null,
              (best, candidate) => best == null || candidate.share > best.share ? candidate : best,
            );
    if (best == null) break;
    mine.add(best);
    rest = _outside(rest, best.stretches);
  }
  if (mine.isEmpty) return found;

  final all = [
    ...kept,
    ...mine,
    for (final loop in unnamed)
      if (!mine.any((progression) => _overlap(loop.stretches, progression.stretches))) loop,
  ].take(_mostProgressions).toList()..sort((a, b) => b.share.compareTo(a.share));
  final together = all.fold(0.0, (sum, progression) => sum + progression.share);
  final isEnough =
      all.first.share >= tuning.minShare || (all.length > 1 && together >= tuning.minShareTogether);
  return isEnough ? all : found;
}

const int _mostProgressions = 2;

FoundProgression? _ownIn(
  List<List<SongStep>> parts,
  KnownProgression own,
  List<KnownProgression> others, {
  required Duration total,
}) {
  final loop = own.steps;
  if (loop.length < _shortestLoop) return null;
  final cover = _coverOf(
    parts,
    loop,
    const [],
    minSteps: loop.length * _minRounds,
    // As for the others: where it never goes round twice unchanged, fewer chords may be wrong.
    roundsPerMistake: _goesRoundUnchanged(parts, loop) ? 1 : 2,
  );
  if (cover.runs.isEmpty) return null;
  final steps = [
    for (final step in loop)
      (
        semitones: step.semitones,
        isMinor: step.isMinor ?? _isMostlyMinor(parts, cover.runs, step.semitones),
      ),
  ];
  return FoundProgression(
    steps: steps,
    name: own.name,
    commonLoopId: others
        .where((other) => !other.hasUsualName && isSameLoop(other.steps, steps))
        .firstOrNull
        ?.name,
    share: cover.length.inMicroseconds / total.inMicroseconds,
    stretches: _stretchesOf(parts, cover.runs, first: 0),
  );
}

bool _goesRoundUnchanged(List<List<SongStep>> parts, List<KnownStep> loop) {
  bool fits(ProgressionStep heard, KnownStep wanted) =>
      heard.semitones == wanted.semitones &&
      (wanted.isMinor == null || heard.isMinor == wanted.isMinor);
  final length = loop.length * _minRounds;
  return parts.any(
    (part) => Iterable<int>.generate(part.length < length ? 0 : part.length - length + 1).any(
      (from) => Iterable<int>.generate(
        length,
      ).every((i) => fits(part[from + i].step, loop[i % loop.length])),
    ),
  );
}

/// How the song plays a chord that may be major or minor.
bool _isMostlyMinor(List<List<SongStep>> parts, List<_Run> runs, int semitones) {
  var minorLead = Duration.zero;
  for (final run in runs) {
    for (final step in parts[run.part].getRange(run.from, run.end)) {
      if (step.step.semitones != semitones) continue;
      minorLead += step.step.isMinor ? step.length : -step.length;
    }
  }
  return minorLead > Duration.zero;
}

bool _overlap(List<SongStretch> a, List<SongStretch> b) =>
    a.any((one) => b.any((other) => one.start < other.end && other.start < one.end));

/// [parts] cut where [stretches] are.
List<List<SongStep>> _outside(List<List<SongStep>> parts, Iterable<SongStretch> stretches) {
  final taken = stretches.toList();
  final rest = <List<SongStep>>[];
  for (final part in parts) {
    var piece = <SongStep>[];
    for (final step in part) {
      if (taken.any((stretch) => step.start < stretch.end && stretch.start < step.end)) {
        if (piece.isNotEmpty) rest.add(piece);
        piece = [];
      } else {
        piece.add(step);
      }
    }
    if (piece.isNotEmpty) rest.add(piece);
  }
  return rest;
}
