import 'lyrics_models.dart';

/// Lyrics text without times (or with times this app cannot read) as plain lines.
///
/// Lines are trimmed; blank lines between verses become one verse break (""); blank lines at
/// the start and end are dropped. Never throws: text with no words gives null.
PlainLyrics? parsePlainLyrics(String text, {required LyricsSource source}) {
  final lines = <String>[];
  for (final rawLine in text.replaceFirst('﻿', '').split(RegExp(r'\r\n|\r|\n'))) {
    final line = rawLine.trim();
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
