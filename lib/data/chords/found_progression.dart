part of 'progression_finder.dart';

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
    this.keyMove = 0,
  });

  /// Counted from the first note of the key found with the chords, also with a [keyMove]. In the order
  /// of the list, so its [stretches] can start with another one of them.
  final List<ProgressionStep> steps;

  /// Its name and numbers count from a key this many semitones higher, because that one fits the song's
  /// chords better (`progression_key.dart`); 0: from the key found with the chords.
  final int keyMove;

  /// The id of the known progression; null: the loop is none of them, or which one is not sure. One
  /// without a usual name has an id too ([KnownProgression.hasUsualName]).
  final String? name;

  /// It has a usual name, also when it is not sure which.
  final bool isWellKnown;

  /// A loop that is none of the known progressions.
  bool get isSongsOwn => name == null && !isWellKnown;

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
    keyMove: keyMove,
  );

  /// Found with the steps counted from a key [move] semitones higher.
  FoundProgression _inMovedKey(int move) => FoundProgression(
    steps: [
      for (final (:semitones, :isMinor) in steps)
        (semitones: pitchClass(semitones + move), isMinor: isMinor),
    ],
    name: name,
    share: share,
    stretches: stretches,
    isWellKnown: isWellKnown,
    isPhrase: isPhrase,
    commonLoopId: commonLoopId,
    keyMove: move,
  );
}
