import 'chord_names.dart';
import 'chord_quality.dart';
import 'known_progressions.dart' show stepNumber;

const List<String> _romanNumbers = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII'];
const int _minorThird = 3;
const int _majorThird = 4;

/// A chord's place in the key. [step] is its number there, as progressions write it: "♭7". [roman] is it
/// as a Roman numeral, and [kind] what follows for the kind of chord: "♭VII" and "7", "vii" and "°".
/// [shortKind] leaves out what the shorter names of [chordNames] do: "maj7" for "maj7♯11".
typedef ChordNumeral = ({String step, String roman, String kind, String shortKind});

extension WrittenNumeral on ChordNumeral {
  /// "♭VII7", "ii7", "vii°".
  String get text => roman + kind;
  String get shortText => roman + shortKind;

  /// In the parts of a chord's name, to stand in its place: the full one first, then a shorter one.
  List<ChordName> get names => [
    (root: roman, rest: kind),
    if (shortKind != kind) (root: roman, rest: shortKind),
  ];
}

/// [chord] in [key], both as the song has them or both moved. The bass note is left out. Null without a
/// key.
ChordNumeral? chordNumeral(
  PlayedChord chord,
  ChordKey key, {
  ChordNotation notation = ChordNotation.full,
}) {
  final first = key.root;
  if (first == null) return null;
  final step = stepNumber(pitchClass(chord.root - first), isMinor: key.isMinor);
  final sign = step.substring(0, step.length - 1);
  final roman = _romanNumbers[int.parse(step[step.length - 1]) - 1];
  final quality = ChordQuality.of(chord.quality);
  final notes = quality.pitchClasses;
  // 7♯9 has both thirds and is major.
  final isLowerCase = notes.contains(_minorThird) && !notes.contains(_majorThird);
  return (
    step: step,
    roman: sign + (isLowerCase ? roman.toLowerCase() : roman),
    kind: _kindAfterNumeral(quality.text(notation)),
    shortKind: _kindAfterNumeral(quality.shortText(notation)),
  );
}

/// What is written after a chord's root, as it is written after its numeral: lower case already says
/// minor, and diminished and augmented have a sign in each notation.
String _kindAfterNumeral(String text) =>
    text.replaceFirst('dim', '°').replaceFirst('aug', '+').replaceFirst(RegExp('^m(?!aj)'), '');
