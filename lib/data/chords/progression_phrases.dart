part of 'progression_finder.dart';

/// These say enough with their three chords. Any other phrase needs [_shortestPhrase] of them: three
/// common chords in a row are in most songs.
const Set<String> _shortPhrases = {'twoFiveOne', 'minorTwoFiveOne', 'tritoneTwoFiveOne'};
const int _shortestPhrase = 4;

/// A longer phrase wins against a shorter one that is a part of it, when it has more than this share of
/// the shorter one's places.
const double _mostPlaces = 0.5;

/// A progression with a usual name that comes back often, but hardly ever twice in a row, so that it is
/// no loop. Only its whole rounds count, from its first chord to its last without a mistake. At
/// most one ([_bestPhraseOf]).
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
  final best = _bestPhraseOf([
    for (final progression in known.where(_canBePhrase))
      if (_phraseOf(progression, parts, total: total) case final phrase
          when _isEnough(phrase, tuning))
        phrase,
  ]);
  return best == null ? const [] : [_phraseFrom(best, known)];
}

/// The whole rounds of [progression] in [parts], and their share of [total].
_Phrase _phraseOf(
  KnownProgression progression,
  List<List<SongStep>> parts, {
  required Duration total,
}) {
  final (:rounds, :length) = _wholeRoundsOf(progression.steps, parts);
  return (
    progression: progression,
    rounds: rounds,
    share: length.inMicroseconds / total.inMicroseconds,
  );
}

/// The song plays [phrase] often enough to show it.
bool _isEnough(_Phrase phrase, ChordProgressionTuning tuning) {
  final isShort = phrase.progression.steps.length < _shortestPhrase;
  return phrase.rounds.length >= tuning.phraseMinRounds &&
      phrase.share >= (isShort ? tuning.phraseMinShare : tuning.longPhraseMinShare);
}

/// Written as in the list, also when its rounds start from another chord.
FoundProgression _phraseFrom(_Phrase phrase, List<KnownProgression> known) => FoundProgression(
  steps: _asSteps(mainFormOf(phrase.progression, known).steps),
  name: phrase.progression.name,
  share: phrase.share,
  isWellKnown: true,
  isPhrase: true,
  stretches: phrase.rounds,
);

typedef _Phrase = ({KnownProgression progression, List<SongStretch> rounds, double share});

/// The one that covers most of the song, or a longer one around it: 2-5-1 is a part of each 6-2-5-1, so
/// it always comes back at least as often.
_Phrase? _bestPhraseOf(List<_Phrase> phrases) {
  _Phrase? mostOf(Iterable<_Phrase> some) =>
      some.isEmpty ? null : some.reduce((best, next) => next.share > best.share ? next : best);
  var best = mostOf(phrases);
  while (best != null) {
    final (:progression, :rounds, share: _) = best;
    final longer = mostOf(
      phrases.where(
        (phrase) =>
            _holds(phrase.progression.steps, progression.steps) &&
            phrase.rounds.length > rounds.length * _mostPlaces,
      ),
    );
    if (longer == null) break;
    best = longer;
  }
  return best;
}

/// [longer] has all of [shorter] in it, in one go, and at least one chord more.
bool _holds(List<KnownStep> longer, List<KnownStep> shorter) {
  bool isAt(int from) => shorter.indexed.every((item) {
    final (index, step) = item;
    final other = longer[from + index];
    return other.semitones == step.semitones &&
        (other.isMinor == null || step.isMinor == null || other.isMinor == step.isMinor);
  });
  return longer.length > shorter.length &&
      Iterable<int>.generate(longer.length - shorter.length + 1).any(isAt);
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
