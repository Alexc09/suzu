import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chord_names.dart';
import 'package:music_player/data/chords/chord_numerals.dart';
import 'package:music_player/data/chords/chord_quality.dart';

/// Every kind of chord on the first note of a key.
const _onFirstNote = {
  '': 'I', 'm': 'i', '7': 'I7', 'M7': 'Imaj7', 'm7': 'i7', 'dim': 'i°', 'dim7': 'i°7', //
  'm7-5': 'i7♭5', 'aug': 'I+', 'sus2': 'Isus2', 'sus4': 'Isus4', '6': 'I6', 'm6': 'i6', //
  '7(9)': 'I9', 'add9': 'Iadd9', '5': 'I5', '-5': 'I(♭5)', '7-5': 'I7♭5', 'mM7': 'i(maj7)', //
  'aug7': 'I+7', 'augM7': 'I+(maj7)', '7sus4': 'I7sus4', 'madd9': 'i(add9)', '69': 'I6/9', //
  'm69': 'i6/9', 'M7(9)': 'Imaj9', 'm7(9)': 'i9', '7(13)': 'I13', '7(b9)': 'I7♭9', //
  '7(#9)': 'I7♯9', '7(#11)': 'I7♯11', '7(b13)': 'I7♭13', '7-5(b13)': 'I7♭5♭13', //
  'M7(b9)': 'Imaj7♭9', 'M7(13)': 'Imaj13', 'M7(#11)': 'Imaj7♯11', 'm7(11)': 'i11', //
  'm7(13)': 'i13', 'm7(b9)': 'i7♭9', 'mM7(9)': 'i(maj9)', 'mM7(13)': 'i(maj13)', //
  'aug7(9)': 'I+9', 'augM7(#9)': 'I+(maj7)♯9', 'add9(#11)': 'Iadd9♯11', 'm7-5(b9)': 'i7♭5♭9', //
  '7(9,13)': 'I13', '7(9,b13)': 'I9♭13', '7(9,#11)': 'I9♯11', '7(b9,#9)': 'I7♭9♯9', //
  '7(b9,13)': 'I13♭9', '7(b9,b13)': 'I7♭9♭13', '7(b9,#11)': 'I7♭9♯11', '7(#9,13)': 'I13♯9', //
  '7(#9,b13)': 'I7♯9♭13', '7(#11,13)': 'I13♯11', 'm7(9,11)': 'i11', 'm7(9,13)': 'i13', //
  'M7(9,13)': 'Imaj13', 'M7(9,#11)': 'Imaj9♯11', '7(9,#11,13)': 'I13♯11', //
  '7(9,#11,b13)': 'I9♯11♭13', 'M7(9,#11,13)': 'Imaj13♯11', //
};

void main() {
  const cMajor = ChordKey(0);
  const cMinor = ChordKey(0, isMinor: true);
  String numeral(int root, String quality, ChordKey key, {int? bass}) =>
      chordNumeral((root: root, quality: quality, bass: bass), key)!.text;

  test('every kind of chord', () {
    expect(_onFirstNote.keys.toSet(), chordQualityNames.toSet());
    for (final quality in chordQualityNames) {
      expect(numeral(0, quality, cMajor), _onFirstNote[quality], reason: quality);
    }
  });

  test('a shorter one for a small place', () {
    String short(String quality) =>
        chordNumeral((root: 10, quality: quality, bass: null), cMajor)!.shortText;
    expect(short('M7(9,#11,13)'), '♭VIImaj7');
    expect(short('7(#9)'), '♭VII7');
    expect(short('7(9)'), '♭VII9');
    expect(short('m7-5'), '♭vii7♭5');
  });

  test('every note, in a major and in a minor key', () {
    String all(ChordKey key, String quality) =>
        [for (var root = 0; root < 12; root++) numeral(root, quality, key)].join(' ');
    expect(all(cMajor, ''), 'I ♭II II ♭III III IV ♭V V ♭VI VI ♭VII VII');
    expect(all(cMajor, 'm'), 'i ♭ii ii ♭iii iii iv ♭v v ♭vi vi ♭vii vii');
    expect(all(cMinor, ''), 'I ♭II II III ♯III IV ♭V V VI ♯VI VII ♯VII');
  });

  test('the usual chords of a key', () {
    const dMajor = ChordKey(2);
    expect(
      [
        for (final (root, quality) in [(4, 'm7'), (9, '7'), (2, 'M7'), (1, 'dim'), (0, '')])
          numeral(root, quality, dMajor),
      ],
      ['ii7', 'V7', 'Imaj7', 'vii°', '♭VII'],
    );
    expect(
      [
        for (final (root, quality) in [(0, 'm'), (2, 'm7-5'), (7, '7'), (3, 'aug'), (11, 'dim7')])
          numeral(root, quality, cMinor),
      ],
      ['i', 'ii7♭5', 'V7', 'III+', '♯vii°7'],
    );
  });

  test('the bass note is left out', () {
    expect(numeral(0, '', cMajor, bass: 4), 'I');
    expect(numeral(7, '7', cMajor, bass: 5), 'V7');
  });

  test('the step is written as in progressions', () {
    expect(chordNumeral((root: 10, quality: 'm7', bass: null), cMajor)!.step, '♭7');
    expect(chordNumeral((root: 10, quality: 'm7', bass: null), cMinor)!.step, '7');
  });

  test('chord and key moved together keep the numeral', () {
    for (var moved = 0; moved < 12; moved++) {
      final root = pitchClass(9 + moved);
      expect(numeral(root, 'm7', cMajor.movedBy(moved)), 'vi7');
      expect(numeral(root, 'm7', cMinor.movedBy(moved)), '♯vi7');
    }
  });

  test('without a key there is none', () {
    expect(chordNumeral((root: 0, quality: '', bass: null), const ChordKey(null)), isNull);
  });
}
