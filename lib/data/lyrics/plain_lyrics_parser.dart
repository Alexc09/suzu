import 'lyrics_models.dart';

/// Lines of an LRC file that hold no lyrics: facts about the file (`[ti:…]`, `[offset:…]`; only the
/// known ones, as `[Chorus: …]` belongs to the lyrics) and times with nothing after them.
final _noLyricsLine = RegExp(
  r'^(?:\[(?:ti|ar|al|au|lr|by|re|ve|tool|length|offset|id|la|#)\s*:.*\]'
  r'|(?:\[\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?\]\s*)+)$',
  caseSensitive: false,
);

/// Lyrics text without times (or with times this app cannot read) as plain lines.
///
/// Lines are trimmed; blank lines between verses become one verse break (""); blank lines at
/// the start and end are dropped, and so are an LRC file's lines without lyrics. Never throws: text
/// with no words gives null.
PlainLyrics? parsePlainLyrics(String text, {required LyricsSource source}) {
  final lines = <String>[];
  for (final rawLine in text.replaceFirst('﻿', '').split(RegExp(r'\r\n|\r|\n'))) {
    final line = rawLine.trim();
    if (_noLyricsLine.hasMatch(line)) continue;
    if (line.isEmpty) {
      if (lines.isNotEmpty && lines.last.isNotEmpty) lines.add('');
    } else {
      lines.add(line);
    }
  }
  while (lines.isNotEmpty && lines.last.isEmpty) {
    lines.removeLast();
  }
  return lines.isEmpty ? null : PlainLyrics(source: source, lines: lines);
}
