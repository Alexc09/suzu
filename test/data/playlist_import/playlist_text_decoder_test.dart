import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/playlist_import/playlist_text_decoder.dart';

void main() {
  const text = '#EXTM3U\nCafé/夜の歌.mp3\n';

  List<int> utf16(String s, {required bool littleEndian}) => [
    for (final unit in s.codeUnits)
      ...littleEndian ? [unit & 0xFF, unit >> 8] : [unit >> 8, unit & 0xFF],
  ];

  test('UTF-8 with a byte order mark drops the mark', () {
    expect(decodePlaylistBytes([0xEF, 0xBB, 0xBF, ...utf8.encode(text)]), text);
  });

  test('UTF-16 LE with a byte order mark', () {
    expect(decodePlaylistBytes([0xFF, 0xFE, ...utf16(text, littleEndian: true)]), text);
  });

  test('UTF-16 BE with a byte order mark', () {
    expect(decodePlaylistBytes([0xFE, 0xFF, ...utf16(text, littleEndian: false)]), text);
  });

  test('UTF-16 keeps characters outside the basic plane (surrogate pairs)', () {
    const emoji = 'a🎵b.mp3';
    expect(decodePlaylistBytes([0xFF, 0xFE, ...utf16(emoji, littleEndian: true)]), emoji);
  });

  test('valid UTF-8 without a mark', () {
    expect(decodePlaylistBytes(utf8.encode(text)), text);
  });

  test('bytes that are not UTF-8 are read as Windows-1252', () {
    // "Café – Ünïcode €.mp3" in Windows-1252: é E9, – 96, Ü DC, ï EF, € 80.
    final bytes = [
      ...ascii.encode('Caf'),
      0xE9,
      0x20,
      0x96,
      0x20,
      0xDC,
      ...ascii.encode('n'),
      0xEF,
      ...ascii.encode('code '),
      0x80,
      ...ascii.encode('.mp3'),
    ];
    expect(decodePlaylistBytes(bytes), 'Café – Ünïcode €.mp3');
  });

  test('undefined Windows-1252 bytes keep their Latin-1 value', () {
    expect(decodePlaylistBytes([0xE9, 0x81]), 'é\u0081');
  });

  test('empty input gives empty text', () {
    expect(decodePlaylistBytes(const []), '');
  });
}
