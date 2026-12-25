import 'package:collection/collection.dart';

import '../../platform/song_lyrics_service.dart';
import 'lyrics_config.dart';
import 'lyrics_limits.dart';
import 'lyrics_models.dart';
import 'synced_lines_builder.dart';

/// ID3 SYLT lyrics as synced lines. Never throws: nothing usable, or more than
/// `lyrics_limits.dart` allows, gives null.
///
/// Taggers write SYLT two ways, and both are read:
/// - one entry per line;
/// - one entry per word or syllable, where an entry starting with a line break ("\n") starts
///   a new line. Lines made of several entries get word timings for karaoke.
/// The line break is stripped from the text either way.
SyncedLyrics? parseSylt(
  List<TimedLyricText> timedLines, {
  LyricsGapConfig gaps = const LyricsGapConfig(),
}) {
  if (timedLines.isEmpty || timedLines.length > maxSyltEntries) return null;
  // Keeps the file's order of equal times: a line comes before its translation.
  final sorted = [...timedLines];
  mergeSort(sorted, compare: (a, b) => a.startMs.compareTo(b.startMs));
  final marksNewLines = sorted.skip(1).any((entry) => _startsNewLine(entry.text));
  final entries = marksNewLines
      ? _wordLevelLines(sorted)
      : [
          for (final entry in sorted)
            if (entry.startMs >= 0)
              TimedLineEntry(startMs: entry.startMs, text: _withoutLineBreaks(entry.text)),
        ];
  final budget = TimedLyricsBudget();
  for (final entry in entries) {
    if (!budget.takes(text: entry.text, wordCount: entry.words.length)) return null;
  }
  final lines = buildSyncedLines(entries, gaps: gaps);
  return lines == null
      ? null
      : SyncedLyrics(source: LyricsSource.embeddedTag, lines: lines);
}

bool _startsNewLine(String text) => text.startsWith('\n') || text.startsWith('\r');

String _withoutLineBreaks(String text) => text.replaceAll(RegExp(r'[\r\n]'), '').trim();

/// Joins word entries into lines: a new line starts at each entry marked with a line break.
List<TimedLineEntry> _wordLevelLines(List<TimedLyricText> sorted) {
  final lines = <TimedLineEntry>[];
  var words = <TimedWordEntry>[];
  void finishLine() {
    if (words.isEmpty) return;
    final kept = [for (final word in words) if (word.text.trim().isNotEmpty) word];
    final text = kept.map((word) => word.text).join().trim();
    lines.add(TimedLineEntry(
      startMs: words.first.startMs,
      text: text,
      // One entry for the whole line is line timing, not word timing.
      words: kept.length < 2 ? const [] : trimWordEnds(kept),
    ));
    words = [];
  }

  for (final (index, entry) in sorted.indexed) {
    if (entry.startMs < 0) continue;
    if (index > 0 && _startsNewLine(entry.text)) finishLine();
    words.add(TimedWordEntry(entry.text.replaceAll(RegExp(r'[\r\n]'), ''), entry.startMs));
  }
  finishLine();
  return lines;
}
