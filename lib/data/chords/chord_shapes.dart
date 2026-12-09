import 'dart:math';

import 'chord_quality.dart';
import 'chord_shape_tables.dart';

/// The instruments with shapes. Strings from the lowest (ukulele: G C E A), as pitch classes.
enum ChordInstrument {
  guitar([4, 9, 2, 7, 11, 4], hasCapo: true),
  piano([]),
  bass([4, 9, 2, 7]),
  ukulele([7, 0, 4, 9], hasCapo: true);

  const ChordInstrument(this.strings, {this.hasCapo = false});

  final List<int> strings;
  final bool hasCapo;

  bool get canBeLeftHanded => strings.isNotEmpty;
}

/// Where the fingers go on a neck, from the lowest string.
class FretShape {
  const FretShape({required this.frets, required this.fingers, this.mainString});

  /// Null: the string is not played. 0: open.
  final List<int?> frets;

  /// 1 index … 4 little finger; 0: open or not played.
  final List<int> fingers;

  /// Bass: the string with the note to play first; the others are drawn softer.
  final int? mainString;

  int get lowestPressedFret {
    final pressed = frets.whereType<int>().where((fret) => fret > 0);
    return pressed.isEmpty ? 0 : pressed.reduce(min);
  }

  /// Fingers that lie on two or more strings.
  List<({int finger, int fret, int from, int to})> get barres => [
    for (var finger = 1; finger <= 4; finger++)
      if (fingers.indexOf(finger) case final from when from != fingers.lastIndexOf(finger))
        (finger: finger, fret: frets[from]!, from: from, to: fingers.lastIndexOf(finger)),
  ];
}

/// Keys on two octaves from C (0 to 23), low to high, with the right hand's fingers (1 = thumb).
class PianoShape {
  const PianoShape({required this.keys, required this.fingers});

  final List<int> keys;
  final List<int> fingers;
}

const int pianoKeyCount = 24;

const Map<String, List<int>> _pianoFingersByQuality = {
  'sus2': [1, 2, 5],
  'sus4': [1, 4, 5],
};
const Map<int, List<int>> _pianoFingersByCount = {
  2: [1, 5],
  3: [1, 3, 5],
  4: [1, 2, 3, 5],
  5: [1, 2, 3, 4, 5],
};

/// A familiar open shape if there is one, else the movable shape that sits lowest on the neck. A
/// kind without a shape gets a simpler chord's ([simplerQuality]).
FretShape fretShape(PlayedChord chord, ChordInstrument instrument) {
  if (instrument == ChordInstrument.bass) return _bassShape(chord);
  final isGuitar = instrument == ChordInstrument.guitar;
  final movable = isGuitar ? guitarMovableShapes : ukuleleMovableShapes;
  // Power chords, triads and their fifths are all in the tables, so something always fits.
  final quality = simplerQuality(chord.quality, movable.containsKey)!;
  final known = (isGuitar ? guitarOpenShapes : ukuleleOpenShapes)[(chord.root, quality)];
  if (known != null) {
    return FretShape(
      frets: [for (final fret in known.frets.split('')) int.tryParse(fret)],
      fingers: _digits(known.fingers),
    );
  }
  return movable[quality]!
      .map((shape) => _slide(shape, chord.root, isGuitar ? instrument.strings : null))
      .reduce((a, b) => b.lowestPressedFret < a.lowestPressedFret ? b : a);
}

List<int> _digits(String text) => [for (final digit in text.split('')) int.parse(digit)];

/// [strings]: the guitar's, whose shapes are placed by a string; null for the ukulele.
FretShape _slide(MovableShape shape, int root, List<int>? strings) {
  var place = pitchClass(root - (strings == null ? shape.root : strings[shape.root]));
  // A shape that would fall off the nut goes up an octave.
  if (shape.frets.any((fret) => fret != null && place + fret < 0)) place += semitonesInOctave;
  final frets = [for (final fret in shape.frets) fret == null ? null : place + fret];
  return FretShape(
    frets: frets,
    fingers: [
      for (final (string, finger) in _digits(shape.fingers).indexed)
        (frets[string] ?? 0) == 0 ? 0 : finger,
    ],
  );
}

/// The root on the E or the A string, the chord's own fifth on the next one, the octave on the one
/// after. A slash chord (C/E) has its bass note and the octave: its fifth may not be in the chord.
FretShape _bassShape(PlayedChord chord) {
  final strings = ChordInstrument.bass.strings;
  final lowest = chord.bass ?? chord.root;
  final onE = pitchClass(lowest - strings[0]);
  final onA = pitchClass(lowest - strings[1]);
  final string = onE <= onA ? 0 : 1;
  final place = min(onE, onA);
  final notes = ChordQuality.of(chord.quality).pitchClasses;
  final fifth = [7, 6, 8].where(notes.contains).firstOrNull;
  final hasFifth = chord.bass == null && fifth != null;
  const stringStep = 5;
  final frets = List<int?>.filled(strings.length, null);
  final fingers = List.filled(strings.length, 0);
  frets[string] = place;
  fingers[string] = place == 0 ? 0 : 1;
  if (hasFifth) {
    frets[string + 1] = place + fifth - stringStep;
    fingers[string + 1] = fifth - stringStep + 1;
  }
  frets[string + 2] = place + 2;
  fingers[string + 2] = hasFifth && fifth == 8 ? 3 : 4;
  return FretShape(frets: frets, fingers: fingers, mainString: string);
}

/// Up from the root. A chord of more than five notes leaves some out: one hand plays it.
PianoShape pianoShape(PlayedChord chord) {
  final name = simplerQuality(
    chord.quality,
    (name) => _pianoFingersByCount.containsKey(ChordQuality.of(name).notes.length),
  )!;
  final shown = ChordQuality.of(name);
  final keys = [
    for (final note in shown.notes)
      chord.root + note >= pianoKeyCount
          ? chord.root + note - semitonesInOctave
          : chord.root + note,
  ]..sort();
  return PianoShape(
    keys: keys,
    fingers: _pianoFingersByQuality[name] ?? _pianoFingersByCount[keys.length]!,
  );
}
