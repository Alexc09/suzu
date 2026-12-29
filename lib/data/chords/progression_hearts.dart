part of 'progression_finder.dart';

/// The heart of a loop is at least this share of its chords: 2-5-1 in 4-1-2-5-1.
const double _minHeartShare = 0.6;

/// 1, 4, 5 and 6m. Loops of any kind play these four in all orders, so a progression of nothing else,
/// such as 1-5-6m-4, is in many of them by chance.
bool _isInMostLoops(KnownStep step) => switch (step) {
  (semitones: 0 || 5 || 7, isMinor: false) || (semitones: 9, isMinor: true) => true,
  _ => false,
};

/// [found], where a loop of the song's own that has a whole progression with a usual name in it shows as
/// that one: 4-1-2-5-1 as 2-5-1. Only progressions that can be a phrase ([_canBePhrase]), because
/// shorter ones are in most loops, and with the limits of a phrase. Never one name twice.
List<FoundProgression> _withHearts(
  ChordTimeline timeline, {
  required List<FoundProgression> found,
  required List<KnownProgression> known,
  required ChordProgressionTuning tuning,
}) {
  if (!found.any((progression) => progression.isSongsOwn)) return found;
  final parts = songStepsOf(timeline, shortestChordBeats: tuning.shortestChordBeats);
  final phrases = [
    for (final progression in known.where(_canBePhrase))
      if (!progression.steps.every(_isInMostLoops)) progression,
  ];
  final heartOf = {
    for (final loop in found.where((progression) => progression.isSongsOwn))
      if (_heartOf(loop, parts, phrases: phrases, tuning: tuning) case final heart?
          when !found.any((other) => other.name == heart.name))
        loop: heart,
  };
  final shown = [
    for (final progression in found)
      if (!heartOf.containsKey(progression)) progression,
  ];
  final total = _lengthOf(parts.expand((part) => part));
  for (final heart in {for (final heart in heartOf.values) heart.name: heart}.values) {
    // The song may play it outside the loop too, but not where another one shows.
    final rest = _outside(parts, [
      for (final progression in shown) ...progression.stretches,
      for (final MapEntry(key: loop, value: other) in heartOf.entries)
        if (other.name != heart.name) ...loop.stretches,
    ]);
    shown.add(_phraseFrom(_phraseOf(heart, rest, total: total), known));
  }
  return shown..sort((a, b) => b.share.compareTo(a.share));
}

/// The progression that [loop] is built around. Null: none that the song plays often enough in it.
KnownProgression? _heartOf(
  FoundProgression loop,
  List<List<SongStep>> parts, {
  required List<KnownProgression> phrases,
  required ChordProgressionTuning tuning,
}) {
  final count = loop.steps.length;
  final twice = [...loop.steps, ...loop.steps];
  final inLoop = _within(parts, loop.stretches);
  final total = _lengthOf(parts.expand((part) => part));
  return _bestPhraseOf([
    for (final progression in phrases)
      if (progression.steps.length < count &&
          progression.steps.length >= count * _minHeartShare &&
          _holds(twice, progression.steps))
        if (_phraseOf(progression, inLoop, total: total) case final phrase
            when _isEnough(phrase, tuning))
          phrase,
  ])?.progression;
}

/// What [parts] play in [stretches].
List<List<SongStep>> _within(List<List<SongStep>> parts, List<SongStretch> stretches) => [
  for (final part in parts)
    for (final stretch in stretches)
      [
        for (final step in part)
          if (step.start < stretch.end && stretch.start < step.end) step,
      ],
];
