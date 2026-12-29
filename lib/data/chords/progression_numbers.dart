import 'chord_names.dart';
import 'chord_quality.dart';
import 'chord_timeline.dart';
import 'known_progressions.dart';
import 'own_progression.dart' show mainFormOf;
import 'progression_finder.dart';
import 'progression_key.dart';
import 'progression_steps.dart';

/// How the steps of one song's progressions are written on the screen: counted from the first note of
/// the key that the app shows for the song, or from the one a fifth away that gave a progression its name
/// ([FoundProgression.keyMove]). The finder counts a minor key from its relative major, and
/// so do lists that belong to no song.
class SongStepNumbers {
  const SongStepNumbers._({
    required this.firstNote,
    required this._semitonesAbove,
    required this._isMinor,
    required this._isKeyFound,
  });

  /// [songKey]: the key shown for the song; null: it has none, and the key found with the chords counts.
  /// Null without any key.
  static SongStepNumbers? of(ChordTimeline timeline, {ChordKey? songKey}) {
    final key = songKey ?? timeline.key;
    final finderFirstNote = firstNoteOf(timeline);
    if (key.root == null || finderFirstNote == null) return null;
    return SongStepNumbers._(
      firstNote: key.root!,
      semitonesAbove: pitchClass(key.root! - finderFirstNote),
      isMinor: key.isMinor,
      isKeyFound: firstNoteOfKey(key) == finderFirstNote,
    );
  }

  /// The note that is 1, before Pitch and capo.
  final int firstNote;

  /// The key they count from, before Pitch and capo.
  ChordKey get key => ChordKey(firstNote, isMinor: _isMinor);

  /// From the finder's first note up to [firstNote].
  final int _semitonesAbove;
  final bool _isMinor;

  /// It has the notes of the key found with the chords. Another one, which the user or the song's tag
  /// gave, counts as it is.
  final bool _isKeyFound;

  int _moveOf(FoundProgression progression) => _isKeyFound ? progression.keyMove : 0;

  /// [progression] counts from another key than [key], the one shown for the song.
  bool countsFromOtherKey(FoundProgression progression) => _moveOf(progression) != 0;

  /// The key that [progression] counts from, before Pitch and capo.
  ChordKey keyOf(FoundProgression progression) => key.movedBy(_moveOf(progression));

  /// [step] is a chord of the scale of [key].
  bool isInKey(ProgressionStep step) => fitsKey(
    pitchClass(step.semitones - _semitonesAbove - (firstNoteOfKey(key)! - firstNote)),
    step.isMinor,
  );

  String numberOf(ProgressionStep step) =>
      stepNumber(pitchClass(step.semitones - _semitonesAbove), isMinor: _isMinor);

  List<String> numbersOf(FoundProgression progression) => [
    for (final (:semitones, :isMinor) in progression.steps)
      numberOf((semitones: semitones - _moveOf(progression), isMinor: isMinor)),
  ];

  /// In a minor key a progression is usually written from 1, as 1-6-3-7. [progression] starts there when
  /// it is the same one from that start too; otherwise the start is what gives it its name. A loop that is
  /// not in [known] stays as the song starts it.
  FoundProgression inUsualOrder(FoundProgression progression, List<KnownProgression> known) {
    final name = progression.name;
    if (!_isMinor || name == null) return progression;
    final steps = progression.steps;
    final start = _startInMinor(
      [for (final step in steps) pitchClass(step.semitones - progression.keyMove)],
      name: name,
      known: known,
      home: _semitonesAbove,
    );
    return start == 0
        ? progression
        : progression.withSteps([...steps.skip(start), ...steps.take(start)]);
  }
}

/// How one progression is written in a major and in a minor key: once for each of its entries that has
/// more or other chords, never again for another starting chord.
typedef ProgressionForms = ({List<List<String>> major, List<List<String>> minor});

/// The 6 of the major scale is the 1 of its relative minor scale.
const int _minorHome = 9;

/// Every form in which [SongStepNumbers] can show the progression [name] of [known], the usual one first.
/// Without the forms in a minor key that need a ♭ or ♯ and have no 1 there: songs in a minor key hardly
/// play them.
ProgressionForms progressionFormsOf(String name, List<KnownProgression> known) {
  final major = <String, List<String>>{};
  final minor = <String, List<String>>{};
  final entries = known.where((progression) => progression.name == name);
  for (final entry in entries.where((entry) => identical(mainFormOf(entry, known), entry))) {
    major.putIfAbsent(entry.numbers, () => entry.numbers.split('-'));
    final steps = [for (final step in entry.steps) step.semitones];
    final start = _startInMinor(steps, name: name, known: known, home: _minorHome);
    final numbers = [
      for (final step in [...steps.skip(start), ...steps.take(start)])
        stepNumber(pitchClass(step - _minorHome), isMinor: true),
    ];
    final hasSign = numbers.any((number) => number.length > 1);
    if (!hasSign || steps.contains(_minorHome)) {
      minor.putIfAbsent(numbers.join('-'), () => numbers);
    }
  }
  return (major: major.values.toList(), minor: minor.values.toList());
}

/// Which of [steps] the progression [name] is written from in a minor key whose first note is [home]:
/// that note, when the progression is the same one from there. Else the first.
int _startInMinor(
  List<int> steps, {
  required String name,
  required List<KnownProgression> known,
  required int home,
}) {
  final start = steps.indexOf(home);
  if (start <= 0) return 0;
  final fromHome = [...steps.skip(start), ...steps.take(start)];
  final isSame = known.any(
    (entry) =>
        entry.name == name &&
        entry.steps.length == steps.length &&
        // Any start gives the same chain, and the same loop without a usual name.
        (entry.isChain ||
            !entry.hasUsualName ||
            entry.steps.indexed.every((step) => step.$2.semitones == fromHome[step.$1])),
  );
  return isSame ? start : 0;
}
