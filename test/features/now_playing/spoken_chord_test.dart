import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/chords/chord_names.dart';
import 'package:music_player/data/chords/chord_quality.dart';
import 'package:music_player/features/now_playing/chords/spoken_chord.dart';

void main() {
  final l10n = AppLocalizationsEn();
  const flatKey = ChordKey(5);
  String spoken(int root, String quality, {int? bass, ChordKey key = flatKey}) =>
      spokenChord(l10n, chordName((root: root, quality: quality, bass: bass), key));

  test('chord names are said as words', () {
    expect(spoken(10, 'M7'), 'B flat major seven');
    expect(spoken(6, 'm', key: const ChordKey(2)), 'F sharp minor');
    expect(spoken(0, ''), 'C major');
    expect(spoken(0, '', bass: 4), 'C major over E');
    expect(spoken(0, '-5'), 'C major flat five');
    expect(spoken(0, 'm7-5', bass: 10), 'C minor seven flat five over B flat');
    expect(spoken(0, 'mM7'), 'C minor major seven');
    expect(spoken(0, 'm69'), 'C minor six nine');
    expect(spoken(0, '7sus4'), 'C seven sus four');
    expect(spokenChord(l10n, null), 'No chord');
  });

  test('both notations are said with the same words', () {
    for (final quality in chordQualityNames) {
      final jazzName = chordName(
        (root: 0, quality: quality, bass: 4),
        flatKey,
        notation: ChordNotation.jazz,
      );
      expect(spokenChord(l10n, jazzName), spoken(0, quality, bass: 4), reason: quality);
    }
  });

  test('every kind of chord has only words', () {
    for (final quality in chordQualityNames) {
      final words = spoken(0, quality).split(' ');
      expect(words, everyElement(matches(RegExp(r'^([A-G]|[a-z]+)$'))), reason: quality);
    }
  });
}
