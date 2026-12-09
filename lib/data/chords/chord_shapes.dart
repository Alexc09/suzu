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
  const PianoShape({required this.keys, required this.fingers, this.leftHandKey});

  final List<int> keys;
  final List<int> fingers;

  /// The bass note of a slash chord, left of [keys].
  final int? leftHandKey;
}

const int pianoKeyCount = 24;

const Map<int, List<int>> _pianoFingersByCount = {
  2: [1, 5],
  3: [1, 3, 5],
  4: [1, 2, 3, 5],
  5: [1, 2, 3, 4, 5],
};

/// Whether the shape has the chord's bass note. If not, the view names it in words.
bool isBassInShape(PlayedChord chord, ChordInstrument instrument) => switch (instrument) {
  _ when chord.bass == null => true,
  ChordInstrument.piano || ChordInstrument.bass => true,
  ChordInstrument.guitar => _guitarBassShape(chord) != null,
  ChordInstrument.ukulele => false,
};

OpenShape? _guitarBassShape(PlayedChord chord) => switch (chord.bass) {
  final bass? => guitarBassShapes[(chord.root, chord.quality, bass)],
  null => null,
};

/// A familiar open shape if there is one, else the movable shape that sits lowest on the neck. A
/// kind without a shape gets a simpler chord's ([simplerQuality]).
FretShape fretShape(PlayedChord chord, ChordInstrument instrument) {
  if (instrument == ChordInstrument.bass) return _bassShape(chord);
  final isGuitar = instrument == ChordInstrument.guitar;
  final movable = isGuitar ? guitarMovableShapes : ukuleleMovableShapes;
  // Power chords, triads and their fifths are all in the tables, so something always fits.
  final quality = simplerQuality(chord.quality, movable.containsKey)!;
  final known =
      (isGuitar ? _guitarBassShape(chord) : null) ??
      (isGuitar ? guitarOpenShapes : ukuleleOpenShapes)[(chord.root, quality)];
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

/// Where a note is lowest on the bass: on the E or the A string.
({int string, int fret}) _lowestOnBass(int note) {
  final strings = ChordInstrument.bass.strings;
  final onE = pitchClass(note - strings[0]);
  final onA = pitchClass(note - strings[1]);
  return onE <= onA ? (string: 0, fret: onE) : (string: 1, fret: onA);
}

int? _fifthOf(PlayedChord chord) =>
    [7, 6, 8].where(ChordQuality.of(chord.quality).pitchClasses.contains).firstOrNull;

/// The root, the chord's own fifth on the next string, the octave on the one after.
FretShape _bassShape(PlayedChord chord) {
  if (chord.bass case final bass?) return _bassSlashShape(chord, bass);
  final (:string, fret: place) = _lowestOnBass(chord.root);
  final fifth = _fifthOf(chord);
  const stringStep = 5;
  final frets = List<int?>.filled(ChordInstrument.bass.strings.length, null);
  final fingers = List.filled(frets.length, 0);
  frets[string] = place;
  fingers[string] = place == 0 ? 0 : 1;
  if (fifth != null) {
    frets[string + 1] = place + fifth - stringStep;
    fingers[string + 1] = fifth - stringStep + 1;
  }
  frets[string + 2] = place + 2;
  fingers[string + 2] = fifth == 8 ? 3 : 4;
  return FretShape(frets: frets, fingers: fingers, mainString: string);
}

/// How many frets above the bass note the hand reaches without moving.
const int _bassReach = 3;

/// C/E: the E is the main note. On the next two strings the root, the fifth or the octave of the bass
/// note, where the hand reaches them or the string is open.
FretShape _bassSlashShape(PlayedChord chord, int bass) {
  final strings = ChordInstrument.bass.strings;
  final (:string, fret: place) = _lowestOnBass(bass);
  final fifth = _fifthOf(chord);
  final wanted = {chord.root, if (fifth != null) pitchClass(chord.root + fifth), bass}.toList();
  final frets = List<int?>.filled(strings.length, null);
  final fingers = List.filled(strings.length, 0);
  frets[string] = place;
  for (final next in [string + 1, string + 2]) {
    for (final note in wanted) {
      final fret = pitchClass(note - strings[next]);
      if (fret != 0 && (fret < place || fret > place + _bassReach)) continue;
      frets[next] = fret;
      wanted.remove(note);
      break;
    }
  }
  // A finger for each fret, from the lowest fret up. A note that needs a fifth finger is left out.
  final pressed = [
    for (final (string, fret) in frets.indexed)
      if (fret != null && fret > 0) (string: string, fret: fret),
  ]..sort((a, b) => a.fret != b.fret ? a.fret - b.fret : a.string - b.string);
  var last = 0;
  for (final (:string, :fret) in pressed) {
    last = max<int>(last + 1, fret - max<int>(1, place) + 1);
    if (last <= 4) {
      fingers[string] = last;
    } else {
      frets[string] = null;
    }
  }
  return FretShape(frets: frets, fingers: fingers, mainString: string);
}

/// Up from the root. A chord of more than five notes leaves some out: one hand plays it. The left hand
/// plays a bass note below the chord, which goes up an octave if there is no room.
PianoShape pianoShape(PlayedChord chord) {
  final name = simplerQuality(
    chord.quality,
    (name) => _pianoFingersByCount.containsKey(ChordQuality.of(name).notes.length),
  )!;
  final shown = ChordQuality.of(name);
  final bass = chord.bass;
  final root = chord.root + (bass != null && bass > chord.root ? semitonesInOctave : 0);
  final keys = [
    for (final note in shown.notes)
      root + note < pianoKeyCount ? root + note : semitonesInOctave + pitchClass(root + note),
  ]..sort();
  return PianoShape(keys: keys, fingers: _pianoFingers(keys), leftHandKey: bass);
}

/// Three keys: the second finger when the upper two are far apart (sus2), the fourth when they are
/// close together (sus4).
List<int> _pianoFingers(List<int> keys) {
  if (keys case [final low, final middle, final high]) {
    if (high - middle <= 2) return const [1, 4, 5];
    if (high - middle >= 5 && middle - low <= 4) return const [1, 2, 5];
  }
  return _pianoFingersByCount[keys.length]!;
}
