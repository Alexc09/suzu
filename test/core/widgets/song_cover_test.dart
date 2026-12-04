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

  test('song durations read like the design', () {
    expect(formatSongDuration(const Duration(minutes: 3, seconds: 16)), '3:16');
    expect(formatSongDuration(const Duration(seconds: 5)), '0:05');
    expect(formatSongDuration(const Duration(hours: 1, minutes: 2, seconds: 5)), '1:02:05');
    expect(formatSongDuration(const Duration(seconds: -3)), '0:00');
  });
}
