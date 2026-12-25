part of 'progression_finder.dart';

/// These say enough with their three chords. Any other phrase needs [_shortestPhrase] of them: three
/// common chords in a row are in most songs.
const Set<String> _shortPhrases = {'twoFiveOne', 'minorTwoFiveOne'};
const int _shortestPhrase = 4;

/// A progression with a usual name that comes back often, but hardly ever twice in a row, so that it is
/// no loop. Only its whole rounds count, from its first chord to its last without a mistake. The one
/// that covers most of the song, or none.
List<FoundProgression> _phrasesIn(
  ChordTimeline timeline, {
  required List<KnownProgression> known,
  required ChordProgressionTuning tuning,
  int keyMove = 0,
}) {
  final parts = songStepsOf(
    timeline,
    shortestChordBeats: tuning.shortestChordBeats,
    keyMove: keyMove,
  );
  final total = _lengthOf(parts.expand((part) => part));
  FoundProgression? best;
  for (final progression in known.where(_canBePhrase)) {
    final (:rounds, :length) = _wholeRoundsOf(progression.steps, parts);
    if (rounds.length < tuning.phraseMinRounds) continue;
    final share = length.inMicroseconds / total.inMicroseconds;
    final minShare = progression.steps.length < _shortestPhrase
        ? tuning.phraseMinShare
        : tuning.longPhraseMinShare;
    if (share < minShare || (best != null && share <= best.share)) continue;
    best = FoundProgression(
      steps: _asSteps(progression.steps),
      name: progression.name,
      share: share,
      isWellKnown: true,
      isPhrase: true,
      stretches: rounds,
    );
  }
  return [?best];
}

bool _canBePhrase(KnownProgression progression) =>
    progression.hasUsualName &&
    !progression.isChain &&
    progression.bars == null &&
    (progression.steps.length >= _shortestPhrase || _shortPhrases.contains(progression.name));

/// Each time that [parts] play all of [loop], and how long its chords last together.
({List<SongStretch> rounds, Duration length}) _wholeRoundsOf(
  List<KnownStep> loop,
  List<List<SongStep>> parts,
) {
  final rounds = <SongStretch>[];
  var length = Duration.zero;
  for (final part in parts) {
    var from = 0;
    while (from + loop.length <= part.length) {
      final end = from + loop.length;
      if (!loop.indexed.every((item) => _isStep(part[from + item.$1].step, item.$2))) {
        from++;
        continue;
      }
      // Up to the next chord, so that a short hole does not come between two rounds.
      rounds.add((
        start: part[from].start,
        end: end < part.length ? part[end].start : part.last.end,
      ));
      length += _lengthOf(part.getRange(from, end));
      from = end;
    }
  }
  return (rounds: rounds, length: length);
}
