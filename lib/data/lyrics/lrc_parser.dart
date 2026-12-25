import 'dart:convert';

import 'lyrics_config.dart';
import 'lyrics_limits.dart';
import 'lyrics_models.dart';
import 'synced_lines_builder.dart';

/// `[mm:ss]`, `[mm:ss.x]`, `[mm:ss.xx]`, `[mm:ss.xxx]` (a `:` before the fraction also seen).
final _timeTag = RegExp(r'^(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?$');

/// `[ar:Artist]`, `[offset:+250]`, `[#:comment]`: tags that hold facts about the file.
final _metadataTag = RegExp(r'^([A-Za-z#][A-Za-z0-9_#-]*)\s*:(.*)$', dotAll: true);

/// Enhanced LRC word times: `<mm:ss.xx>`.
final _wordTag = RegExp(r'<(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?>');

/// The next bracket at a place in a line (used with `matchAsPrefix`).
final _leadingBracket = RegExp(r'\s*\[([^\]\[]*)\]');

/// Parses LRC text: line times, several times per line, `[offset:±ms]`, enhanced LRC word
/// times, and translations (see `buildSyncedLines` for the translation and gap rules).
///
/// Metadata tags (`[ar:…]`, `[ti:…]`, `[length:…]`) are ignored; so are lines without a time.
/// `[offset:+ms]` makes the lyrics come sooner (time = tag − offset), as in the LRC format.
/// Never throws: text without any timed line, or with more than `lyrics_limits.dart` allows, gives
/// null (the caller then shows it as plain).
SyncedLyrics? parseLrc(
  String text, {
  required LyricsSource source,
  LyricsGapConfig gaps = const LyricsGapConfig(),
}) {
  if (text.length > maxLyricsLength) return null;
  var offsetMs = 0;
  final budget = TimedLyricsBudget();
  final rawEntries = <TimedLineEntry>[];
  for (final rawLine in LineSplitter.split(text.replaceFirst('﻿', ''))) {
    var position = 0;
    final times = <int>{};
    while (true) {
      final match = _leadingBracket.matchAsPrefix(rawLine, position);
      if (match == null) break;
      final inside = match.group(1)!.trim();
      final timeMs = _timeMs(_timeTag.firstMatch(inside));
      if (timeMs != null) {
        times.add(timeMs);
        if (times.length > maxTimedLines) return null;
      } else {
        final metadata = _metadataTag.firstMatch(inside);
        if (metadata == null || times.isNotEmpty) break;
        if (metadata.group(1)!.toLowerCase() == 'offset') {
          offsetMs = int.tryParse(metadata.group(2)!.trim().replaceFirst('+', '')) ?? offsetMs;
        }
      }
      position = match.end;
    }
    if (times.isEmpty) continue;
    final line = _lineContent(rawLine.substring(position));
    if (!budget.takes(text: line.text, wordCount: line.words.length, times: times.length)) {
      return null;
    }
    final sungAtMs = _timeOfWords(line.words, times);
    for (final startMs in times) {
      rawEntries.add(
        TimedLineEntry(
          startMs: sungAtMs,
          text: line.text,
          words: line.words,
          knownEndMs: line.knownEndMs,
        ).movedBy(startMs - sungAtMs),
      );
    }
  }

  final entries = [for (final entry in rawEntries) entry.movedBy(-offsetMs)];
  final lines = buildSyncedLines(entries, gaps: gaps);
  return lines == null ? null : SyncedLyrics(source: source, lines: lines);
}

/// Which of a repeated line's [times] its [words] were timed for: the nearest one. They come once
/// in the file, for one of the times the line is sung.
int _timeOfWords(List<TimedWordEntry> words, Set<int> times) {
  if (words.isEmpty) return times.first;
  int distance(int timeMs) => (words.first.startMs - timeMs).abs();
  return times.reduce((a, b) => distance(b) < distance(a) ? b : a);
}

/// [match] of a time tag in milliseconds, or null when it is not a valid time.
int? _timeMs(RegExpMatch? match) {
  if (match == null) return null;
  final minutes = int.parse(match.group(1)!);
  final seconds = int.parse(match.group(2)!);
  if (seconds >= 60) return null;
  final fraction = match.group(3);
  // "5" is tenths, "05" hundredths, "005" thousandths of a second.
  final fractionMs = fraction == null ? 0 : int.parse(fraction.padRight(3, '0'));
  return (minutes * 60 + seconds) * 1000 + fractionMs;
}

/// The words and plain text of what follows a line's time tags.
({String text, List<TimedWordEntry> words, int? knownEndMs}) _lineContent(String content) {
  final tags = _wordTag.allMatches(content).toList();
  if (tags.isEmpty) return (text: content.trim(), words: const [], knownEndMs: null);
  final words = <TimedWordEntry>[];
  int? knownEndMs;
  final textBefore = content.substring(0, tags.first.start);
  final buffer = StringBuffer(textBefore);
  for (final (index, tag) in tags.indexed) {
    final startMs = _timeMs(tag);
    final wordEnd = index + 1 < tags.length ? tags[index + 1].start : content.length;
    final wordText = content.substring(tag.end, wordEnd);
    buffer.write(wordText);
    if (startMs == null) continue;
    if (wordText.isEmpty) {
      // A tag after the last word says when the line ends; two tags in a row keep the later.
      if (index + 1 == tags.length) knownEndMs = startMs;
      continue;
    }
    words.add(TimedWordEntry(wordText, startMs));
  }
  final text = buffer.toString().trim();
  // Text before the first word tag has no time of its own: word timing would be wrong, so the
  // line is kept without it.
  if (textBefore.trim().isNotEmpty || words.isEmpty) {
    return (text: text, words: const [], knownEndMs: null);
  }
  return (text: text, words: trimWordEnds(words), knownEndMs: knownEndMs);
}
