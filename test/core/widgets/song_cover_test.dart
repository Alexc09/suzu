import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/format/duration_format.dart';
import 'package:music_player/core/widgets/song_cover.dart';

void main() {
  // Expected values come from running the prototype's own JS (tonal-app.js `hash`, `coverHTML`
  // and `firstChar`) in node on 2026-12-04.
  test('default cover hue matches the prototype', () {
    expect(defaultCoverHue('song-1'), 294);
    expect(defaultCoverHue('42'), 316);
    expect(defaultCoverHue('x'), 272);
    expect(defaultCoverHue('テスト'), 272);
    expect(defaultCoverHue('Powder Snow'), 294);
  });

  test('cover letter skips leading spaces, punctuation, symbols and digits', () {
    expect(coverInitial('3-03. Song'), 'S');
    expect(coverInitial('  ★ hello'), 'H');
    expect(coverInitial('ことば'), 'こ');
    expect(coverInitial('123'), '1');
    expect(coverInitial('élan'), 'É');
    expect(coverInitial('🎵 abc'), 'A');
    expect(coverInitial(''), '?');
  });

  test('cover letter is the same Unicode-aware first letter for every script (R1-D11)', () {
    expect(coverInitial('Morning Light'), 'M');
    expect(coverInitial('أغنية تجريبية'), 'أ');
    expect(coverInitial('\u0627\u0654غنية'), '\u0627\u0654', reason: 'alef + combining hamza');
    expect(coverInitial('한여름'), '한');
    expect(coverInitial('\u1112\u1161\u11ab여름'), '\u1112\u1161\u11ab', reason: 'decomposed 한');
    expect(coverInitial('e\u0301clair'), 'E\u0301');
    expect(coverInitial('🎵'), '🎵');
    expect(coverInitial('👩‍🎤'), '👩‍🎤', reason: 'a joined emoji stays whole');
    expect(coverInitial('  "(hello)"'), 'H');
    expect(coverInitial('   '), '?');
  });

  test('song durations read like the design', () {
    expect(formatSongDuration(const Duration(minutes: 3, seconds: 16)), '3:16');
    expect(formatSongDuration(const Duration(seconds: 5)), '0:05');
    expect(formatSongDuration(const Duration(hours: 1, minutes: 2, seconds: 5)), '1:02:05');
    // A long mix: hours, not "354:00" (design §1k).
    expect(formatSongDuration(const Duration(minutes: 354)), '5:54:00');
    expect(formatSongDuration(const Duration(seconds: -3)), '0:00');
  });
}
