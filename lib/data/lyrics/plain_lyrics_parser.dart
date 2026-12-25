import 'dart:convert';

import 'lyrics_limits.dart';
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
/// the start and end are dropped, and so are an LRC file's lines without lyrics. A line
/// over [maxLyricLineLength] becomes several. Never throws: text with no words, or over
/// [maxLyricsLength], gives null.
PlainLyrics? parsePlainLyrics(String text, {required LyricsSource source}) {
  if (text.length > maxLyricsLength) return null;
  final lines = <String>[];
  for (final rawLine in LineSplitter.split(text.replaceFirst('﻿', ''))) {
    final line = rawLine.trim();
    if (_noLyricsLine.hasMatch(line)) continue;
    if (line.isEmpty) {
      if (lines.isNotEmpty && lines.last.isNotEmpty) lines.add('');
    } else {
      lines.addAll(_shortLines(line).where((part) => part.isNotEmpty));
    }
  }
  while (lines.isNotEmpty && lines.last.isEmpty) {
    lines.removeLast();
  }
  return lines.isEmpty ? null : PlainLyrics(source: source, lines: lines);
}

/// [line] in parts of at most [maxLyricLineLength], cut at a space where there is one.
Iterable<String> _shortLines(String line) sync* {
  var start = 0;
  while (line.length - start > maxLyricLineLength) {
    final longestEnd = start + maxLyricLineLength;
    final space = line.substring(start, longestEnd + 1).lastIndexOf(' ');
    var end = space > 0 ? start + space : longestEnd;
    // Never between the two halves of one character, such as an emoji.
    if ((line.codeUnitAt(end) & 0xFC00) == 0xDC00) end--;
    yield line.substring(start, end).trim();
    start = end;
  }
  yield line.substring(start).trim();
}
