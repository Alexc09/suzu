import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chord_names.dart';
import 'package:music_player/data/chords/chord_quality.dart';
import 'package:music_player/data/chords/chord_shapes.dart';
import 'package:music_player/platform/models.dart' show SongChord;

PlayedChord chord(int root, [String quality = '', int? bass]) =>
    (root: root, quality: quality, bass: bass);

String frets(PlayedChord chord, ChordInstrument instrument) =>
    fretShape(chord, instrument).frets.map((fret) => fret ?? 'x').join(' ');

String written(PlayedChord chord, [ChordKey key = const ChordKey(0)]) {
  final name = chordName(chord, key);
  return name.root + name.rest;
}

void main() {
  test('every kind on every root has a playable shape with only notes of the chord', () {
    expect(chordQualityNames.toSet(), hasLength(62));
    for (final quality in chordQualityNames) {
      for (var root = 0; root < semitonesInOctave; root++) {
        final played = chord(root, quality);
        final allowed = {
          for (final note in ChordQuality.of(quality).pitchClasses) pitchClass(root + note),
        };
        for (final instrument in ChordInstrument.values.where((i) => i.strings.isNotEmpty)) {
          final shape = fretShape(played, instrument);
          final why = '$root "$quality" ${instrument.name} ${shape.frets}';
          final notes = {
            for (final (string, fret) in shape.frets.indexed)
              if (fret != null) pitchClass(instrument.strings[string] + fret),
          };
          expect(allowed.containsAll(notes), isTrue, reason: why);
          expect(notes, contains(root), reason: why);
          final pressed = shape.frets.whereType<int>().where((fret) => fret > 0);
          if (pressed.isNotEmpty) {
            expect(
              pressed.reduce((a, b) => a > b ? a : b) - shape.lowestPressedFret,
              lessThan(4),
              reason: why,
            );
          }
          for (final (string, fret) in shape.frets.indexed) {
            expect(shape.fingers[string] > 0, (fret ?? 0) > 0, reason: why);
          }
          for (final barre in shape.barres) {
            for (final (string, finger) in shape.fingers.indexed) {
              if (finger == barre.finger) expect(shape.frets[string], barre.fret, reason: why);
            }
          }
        }
        final piano = pianoShape(played);
        expect(piano.keys, hasLength(piano.fingers.length));
        expect(piano.keys.toSet(), hasLength(piano.keys.length));
        expect(piano.keys.every((key) => key >= 0 && key < pianoKeyCount), isTrue);
        expect(allowed.containsAll(piano.keys.map(pitchClass)), isTrue);
      }
    }
  });

  test('familiar shapes first, else the lowest movable one', () {
    expect(frets(chord(0), ChordInstrument.guitar), 'x 3 2 0 1 0');
    expect(frets(chord(5), ChordInstrument.guitar), '1 3 3 2 1 1');
    expect(frets(chord(0), ChordInstrument.ukulele), '0 0 0 3');
    expect(frets(chord(0), ChordInstrument.bass), 'x 3 5 5');
  });

  test('every slash chord: only right notes, the bass note lowest or named in words', () {
    var known = 0;
    for (final quality in chordQualityNames) {
      for (var root = 0; root < semitonesInOctave; root++) {
        for (var bass = 0; bass < semitonesInOctave; bass++) {
          if (bass == root) continue;
          final played = chord(root, quality, bass);
          final why = '$root "$quality" / $bass';
          final chordNotes = {
            for (final note in ChordQuality.of(quality).pitchClasses) pitchClass(root + note),
          };
          for (final instrument in ChordInstrument.values.where((i) => i.strings.isNotEmpty)) {
            final shape = fretShape(played, instrument);
            final notes = [
              for (final (string, fret) in shape.frets.indexed)
                if (fret != null) pitchClass(instrument.strings[string] + fret),
            ];
            expect({...chordNotes, bass}.containsAll(notes), isTrue, reason: '$why $instrument');
            expect(shape.fingers.every((finger) => finger <= 4), isTrue, reason: why);
            final pressed = shape.frets.whereType<int>().where((fret) => fret > 0);
            for (final fret in pressed) {
              expect(fret - shape.lowestPressedFret, lessThan(4), reason: '$why $instrument');
            }
            if (isBassInShape(played, instrument)) {
              expect(notes.first, bass, reason: '$why $instrument');
              if (instrument == ChordInstrument.guitar) known++;
            } else {
              expect(shape.frets, fretShape(chord(root, quality), instrument).frets);
            }
          }
          final piano = pianoShape(played);
          expect(piano.leftHandKey, bass);
          expect(piano.keys.first, greaterThan(bass), reason: why);
          expect(piano.keys.last, lessThan(pianoKeyCount), reason: why);
          expect(piano.keys.toSet(), hasLength(piano.fingers.length), reason: why);
          expect(chordNotes.containsAll(piano.keys.map(pitchClass)), isTrue, reason: why);
        }
      }
    }
    expect(known, 47);
    expect(frets(chord(0, '', 4), ChordInstrument.guitar), '0 3 2 0 1 0');
    expect(frets(chord(0, '', 4), ChordInstrument.bass), '0 3 2 x', reason: 'E, then C and E');
    expect(pianoShape(chord(0, '', 4)).keys, [12, 16, 19]);
    expect(pianoShape(chord(7, '', 2)).keys, [7, 11, 14]);
  });

  test('in a small place the brackets go first, then the bass note', () {
    List<String> names(PlayedChord chord) => [
      for (final name in chordNames(chord, const ChordKey(0))) name.root + name.rest,
    ];
    expect(names(chord(0)), ['C']);
    expect(names(chord(0, '', 4)), ['C/E', 'C']);
    expect(names(chord(6, 'mM7', 10)), ['F♯m(maj7)/A♯', 'F♯m/A♯', 'F♯m']);
    expect(names(chord(0, '7(9,b13)')), ['C9♭13', 'C7']);
    expect(names(chord(0, 'm7(9)')), ['Cm9'], reason: 'Cm7 is no shorter');
  });

  test('a kind without a shape gets the fullest simpler chord', () {
    bool hasGuitarShape(String name) =>
        const {'', 'm', '7', 'm7', 'M7', 'sus4', '6'}.contains(name);
    expect(simplerQuality('7(b9,13)', hasGuitarShape), '7');
    expect(simplerQuality('m7(9,11)', hasGuitarShape), 'm7');
    expect(simplerQuality('7sus4', hasGuitarShape), 'sus4');
    expect(simplerQuality('mM7', hasGuitarShape), 'm');
  });

  test('every kind has a readable name', () {
    expect(written(chord(0)), 'C');
    expect(written(chord(9, 'm7(9)')), 'Am9');
    expect(written(chord(7, '7(b9,13)')), 'G13♭9');
    expect(written(chord(11, 'm7-5')), 'Bm7♭5');
    expect(written(chord(5, 'M7(9,#11)')), 'Fmaj9♯11');
    expect(written(chord(0, '-5')), 'C(♭5)');
    expect(written(chord(2, '', 6)), 'D/F♯');
    expect(written(chord(0, 'not a kind')), 'C');
    for (final quality in chordQualityNames) {
      expect(ChordQuality.of(quality).text, isNot(matches(r'[#\-,]')), reason: quality);
    }
  });

  test('sharps or flats follow the key after pitch and capo', () {
    const cMajor = ChordKey(0);
    expect(written(chord(10), cMajor), 'A♯');
    expect(written(chord(10), cMajor.movedBy(5)), 'B♭', reason: 'F major has flats');
    expect(written(chord(10), const ChordKey(null).movedBy(5)), 'A♯', reason: 'key unknown');
    expect(written(chord(3), const ChordKey(0, isMinor: true)), 'E♭');
  });

  test('pitch and capo move root and bass together, around the octave', () {
    const song = SongChord(
      start: Duration.zero,
      end: Duration(seconds: 1),
      rootPitchClass: 0,
      bassPitchClass: 4,
    );
    expect(playedChord(song, semitones: 1 - 3), chord(10, '', 2));
    expect(
      playedChord(const SongChord(start: Duration.zero, end: Duration.zero, rootPitchClass: null)),
      isNull,
    );
  });
}
