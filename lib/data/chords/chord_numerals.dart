import 'chord_names.dart';
import 'chord_quality.dart';
import 'known_progressions.dart' show stepNumber;

const List<String> _romanNumbers = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII'];
const int _minorThird = 3;
const int _majorThird = 4;

/// A chord's place in the key. [step] is its number there, as progressions write it: "♭7". [text] is its
/// Roman numeral with the kind of chord: "♭VII7", "ii7", "vii°". [shortText] leaves out what the shorter
/// names of [chordNames] do: "Imaj7" for "Imaj7♯11".
typedef ChordNumeral = ({String step, String text, String shortText});

/// [chord] in [key], both as the song has them or both moved. The bass note is left out. Null without a
/// key.
ChordNumeral? chordNumeral(PlayedChord chord, ChordKey key) {
  final first = key.root;
  if (first == null) return null;
  final step = stepNumber(pitchClass(chord.root - first), isMinor: key.isMinor);
  final sign = step.substring(0, step.length - 1);
  final roman = _romanNumbers[int.parse(step[step.length - 1]) - 1];
  final quality = ChordQuality.of(chord.quality);
  final notes = quality.pitchClasses;
  // 7♯9 has both thirds and is major.
  final isLowerCase = notes.contains(_minorThird) && !notes.contains(_majorThird);
  final numeral = sign + (isLowerCase ? roman.toLowerCase() : roman);
  return (
    step: step,
    text: numeral + _kindAfterNumeral(quality.text),
    shortText: numeral + _kindAfterNumeral(quality.shortText),
  );
}

/// What is written after a chord's root, as it is written after its numeral: lower case already says
/// minor, and diminished and augmented have a sign.
String _kindAfterNumeral(String text) =>
    text.replaceFirst('dim', '°').replaceFirst('aug', '+').replaceFirst(RegExp('^m(?!aj)'), '');
