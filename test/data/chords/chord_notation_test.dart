import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chord_names.dart';
import 'package:music_player/data/chords/chord_numerals.dart';
import 'package:music_player/data/chords/chord_quality.dart';

/// Every kind of chord that jazz writes in another way, on C.
const _otherInJazz = {
  'M7': 'M7', 'dim': '°', 'dim7': '°7', 'm7-5': 'ø', 'aug': '+', 'mM7': 'm(M7)', 'aug7': '+7', //
  'augM7': '+(M7)', 'M7(9)': 'M9', 'M7(b9)': 'M7♭9', 'M7(13)': 'M13', 'M7(#11)': 'M7♯11', //
  'mM7(9)': 'm(M9)', 'mM7(13)': 'm(M13)', 'aug7(9)': '+9', 'augM7(#9)': '+(M7)♯9', //
  'm7-5(b9)': 'ø♭9', 'M7(9,13)': 'M13', 'M7(9,#11)': 'M9♯11', 'M7(9,#11,13)': 'M13♯11', //
};

void main() {
  String full(String quality) => ChordQuality.of(quality).text();
  String jazz(String quality) => ChordQuality.of(quality).text(ChordNotation.jazz);
  String shortFull(String quality) => ChordQuality.of(quality).shortText();
  String shortJazz(String quality) => ChordQuality.of(quality).shortText(ChordNotation.jazz);

  test('jazz has its own signs; every other kind is written as in full', () {
    for (final quality in chordQualityNames) {
      expect(jazz(quality), _otherInJazz[quality] ?? full(quality), reason: quality);
    }
  });

  test('no word of the full names is left in jazz', () {
    for (final quality in chordQualityNames) {
      for (final text in [jazz(quality), shortJazz(quality)]) {
        expect(text, isNot(matches(RegExp('maj|dim|aug'))), reason: quality);
      }
    }
  });

  test('two kinds with different full names have different names in jazz, also in short', () {
    for (final a in chordQualityNames) {
      for (final b in chordQualityNames) {
        expect(jazz(a) == jazz(b), full(a) == full(b), reason: '$a, $b');
        expect(shortJazz(a) == shortJazz(b), shortFull(a) == shortFull(b), reason: '$a, $b');
      }
    }
  });

  test('names of a chord with a bass note, the full one first', () {
    List<String> names(PlayedChord chord) => [
      for (final name in chordNames(chord, const ChordKey(5), notation: ChordNotation.jazz))
        name.root + name.rest,
    ];
    expect(names((root: 10, quality: 'M7(9,#11)', bass: 2)), ['B♭M9♯11/D', 'B♭M7/D', 'B♭M7']);
    expect(names((root: 4, quality: 'm7-5(b9)', bass: null)), ['Eø♭9', 'Eø']);
  });

  test('numerals follow', () {
    String numeral(int root, String quality) => chordNumeral(
      (root: root, quality: quality, bass: null),
      const ChordKey(0),
      notation: ChordNotation.jazz,
    )!.text;
    expect(numeral(5, 'M7'), 'IVM7');
    expect(numeral(2, 'm7'), 'ii7');
    expect(numeral(11, 'dim'), 'vii°');
    expect(numeral(11, 'm7-5'), 'viiø');
    expect(numeral(0, 'aug'), 'I+');
    expect(numeral(9, 'mM7'), 'vi(M7)');
  });

  test('a numeral in the parts of a name', () {
    final numeral = chordNumeral(
      (root: 10, quality: 'M7(9,#11,13)', bass: null),
      const ChordKey(0),
      notation: ChordNotation.jazz,
    )!;
    expect(numeral.names, [(root: '♭VII', rest: 'M13♯11'), (root: '♭VII', rest: 'M7')]);
  });
}
