import 'chord_quality.dart';

const List<String> _sharpNames = [
  'C', 'C♯', 'D', 'D♯', 'E', 'F', 'F♯', 'G', 'G♯', 'A', 'A♯', 'B', //
];
const List<String> _flatNames = [
  'C', 'D♭', 'D', 'E♭', 'E', 'F', 'G♭', 'G', 'A♭', 'A', 'B♭', 'B', //
];
const Set<int> _flatMajorKeys = {5, 10, 3, 8, 1};
const Set<int> _flatMinorKeys = {2, 7, 0, 5, 10, 3};

/// The key that decides between sharps and flats. An unknown key is written with sharps.
class ChordKey {
  const ChordKey(this.root, {this.isMinor = false});

  final int? root;
  final bool isMinor;

  /// The key after Pitch and capo.
  ChordKey movedBy(int semitones) =>
      root == null ? this : ChordKey(pitchClass(root! + semitones), isMinor: isMinor);

  bool get usesFlats => (isMinor ? _flatMinorKeys : _flatMajorKeys).contains(root);

  String noteName(int note) => (usesFlats ? _flatNames : _sharpNames)[pitchClass(note)];
}

/// A chord's name in the parts the screen draws at different sizes.
typedef ChordName = ({String root, String rest});

ChordName chordName(PlayedChord chord, ChordKey key) {
  final bass = chord.bass;
  return (
    root: key.noteName(chord.root),
    rest: ChordQuality.of(chord.quality).text + (bass == null ? '' : '/${key.noteName(bass)}'),
  );
}
