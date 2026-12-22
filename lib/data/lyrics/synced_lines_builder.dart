import 'dart:math' as math;

import 'lyrics_config.dart';
import 'lyrics_models.dart';

/// A word as read from a file: only its start is known for sure.
class TimedWordEntry {
  const TimedWordEntry(this.text, this.startMs);
  final String text;
  final int startMs;
}

/// One timed entry as read from a file (an LRC line with one of its time tags, or a SYLT
/// line), before sorting, translations and gaps.
class TimedLineEntry {
  const TimedLineEntry({
    required this.startMs,
    required this.text,
    this.words = const [],
    this.knownEndMs,
  });

  final int startMs;
  final String text;
  final List<TimedWordEntry> words;

  /// When the line is known to end: a time tag after the last word (enhanced LRC).
  final int? knownEndMs;

  bool get isEmpty => text.trim().isEmpty;

  TimedLineEntry movedBy(int ms) => TimedLineEntry(
    startMs: startMs + ms,
    text: text,
    words: [for (final word in words) TimedWordEntry(word.text, word.startMs + ms)],
    knownEndMs: knownEndMs == null ? null : knownEndMs! + ms,
  );

  /// The part from the song's start on: an offset can move a line before it.
  TimedLineEntry get insideSong => TimedLineEntry(
    startMs: math.max(0, startMs),
    text: text,
    words: [for (final word in words) TimedWordEntry(word.text, math.max(0, word.startMs))],
    knownEndMs: knownEndMs == null ? null : math.max(0, knownEndMs!),
  );
}

/// Turns timed entries from any synced format into the lines the lyrics view shows.
///
/// Rules (one place for LRC and SYLT):
/// - Entries are sorted by start time; entries with the same time keep their file order.
/// - **Translation:** of the entries that share one start time, the first with text is the
///   line and the second is its translation (the usual convention of LRC files with
///   translations, for example from NetEase or QQ Music exports). A third one is dropped.
/// - Times before the song's start (an offset) become 0, only after the lines are paired by time:
///   two lines moved there are still two lines.
/// - A line ends where the next one starts.
/// - **Instrumental gaps** (design: three dots that fill as the gap passes):
///   - an empty line becomes a gap that lasts until the next line, when that is at least
///     [LyricsGapConfig.minGapMs]; shorter empty lines are dropped. An empty last line is an
///     outro gap that lasts to the song's end;
///   - after a line whose end is known (a time tag after its last word), a silence of at least
///     `minGapMs` before the next line becomes a gap;
///   - when the first line starts at least [LyricsGapConfig.introMinMs] in, the song's start
///     is a gap;
///   - gaps next to each other merge.
/// - Word ends: each word ends where the next starts; the last word ends at the line's known
///   end, else where the line ends.
///
/// Returns null when no entry has text.
List<LyricLine>? buildSyncedLines(
  List<TimedLineEntry> entries, {
  LyricsGapConfig gaps = const LyricsGapConfig(),
}) {
  if (!entries.any((entry) => !entry.isEmpty)) return null;
  final sorted = [for (final (index, entry) in entries.indexed) (index: index, entry: entry)]
    ..sort((a, b) {
      final byTime = a.entry.startMs.compareTo(b.entry.startMs);
      return byTime != 0 ? byTime : a.index.compareTo(b.index);
    });

  final groups = <_Group>[];
  for (final (index: _, :entry) in sorted) {
    if (groups.isEmpty || groups.last.fileTimeMs != entry.startMs) {
      groups.add(_Group(entry.startMs));
    }
    final group = groups.last;
    if (entry.isEmpty) continue;
    if (group.line == null) {
      group.line = entry.insideSong;
    } else {
      group.translation ??= entry.text.trim();
    }
  }

  final lines = <LyricLine>[];
  for (final (index, group) in groups.indexed) {
    final nextStartMs = index + 1 < groups.length ? groups[index + 1].startMs : null;
    final line = group.line;
    if (line == null) {
      final lastsLongEnough = nextStartMs == null || nextStartMs - group.startMs >= gaps.minGapMs;
      if (lastsLongEnough) _addGap(lines, group.startMs, nextStartMs);
      continue;
    }
    final knownEndMs = line.knownEndMs;
    final hasSilenceAfter =
        knownEndMs != null &&
        knownEndMs >= group.startMs &&
        nextStartMs != null &&
        nextStartMs - knownEndMs >= gaps.minGapMs;
    final lineEndMs = hasSilenceAfter ? knownEndMs : nextStartMs;
    lines.add(
      LyricLine(
        startMs: group.startMs,
        endMs: lineEndMs,
        text: line.text.trim(),
        words: _words(line, lineEndMs ?? knownEndMs),
        translation: group.translation,
      ),
    );
    if (hasSilenceAfter) _addGap(lines, knownEndMs, nextStartMs);
  }

  final first = lines.first;
  if (!first.isGap && first.startMs >= gaps.introMinMs) {
    lines.insert(0, LyricLine.gap(startMs: 0, endMs: first.startMs));
  }
  return lines;
}

class _Group {
  _Group(this.fileTimeMs);

  /// Below 0 when an offset moved it before the song's start.
  final int fileTimeMs;
  int get startMs => math.max(0, fileTimeMs);
  TimedLineEntry? line;
  String? translation;
}

void _addGap(List<LyricLine> lines, int startMs, int? endMs) {
  if (lines.isNotEmpty && lines.last.isGap) {
    final previous = lines.removeLast();
    lines.add(LyricLine.gap(startMs: previous.startMs, endMs: endMs));
  } else {
    lines.add(LyricLine.gap(startMs: startMs, endMs: endMs));
  }
}

List<LyricWord> _words(TimedLineEntry line, int? lineEndMs) {
  final words = line.words;
  return [
    for (final (index, word) in words.indexed)
      LyricWord(
        text: word.text,
        startMs: word.startMs,
        endMs: _atLeast(
          word.startMs,
          index + 1 < words.length
              ? words[index + 1].startMs
              : line.knownEndMs ?? lineEndMs ?? word.startMs,
        ),
      ),
  ];
}

/// A word never ends before it starts (badly ordered tags in a file).
int _atLeast(int startMs, int endMs) => endMs < startMs ? startMs : endMs;

/// [words] with no space before the first word or after the last, and no empty words, so the
/// words joined equal the line's trimmed text.
List<TimedWordEntry> trimWordEnds(List<TimedWordEntry> words) {
  final last = words.length - 1;
  final trimmed = [
    for (final (index, word) in words.indexed)
      TimedWordEntry(switch ((index == 0, index == last)) {
        (true, true) => word.text.trim(),
        (true, false) => word.text.trimLeft(),
        (false, true) => word.text.trimRight(),
        (false, false) => word.text,
      }, word.startMs),
  ];
  return [
    for (final word in trimmed)
      if (word.text.isNotEmpty) word,
  ];
}
