import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

import 'lyrics_config.dart';
import 'lyrics_models.dart';

/// Tells timed lyrics apart by when their lines start. A corrected word keeps the key; lyrics timed
/// for another recording, or for the cut song, have another one.
String lyricTimesKey(SyncedLyrics lyrics) {
  final starts = [
    for (final line in lyrics.lines)
      if (!line.isGap) line.startMs,
  ];
  return sha256.convert(utf8.encode(starts.join(','))).toString();
}

/// [lyrics] of a song that lost its first [cutMs]: everything comes that much sooner, and what was
/// over before the cut is gone.
///
/// A line that the cut goes through keeps its whole text and starts below 0, and so do its words:
/// their karaoke filling and the chords above them are then right from the first moment. A gap starts
/// at 0 instead, and goes when less than [LyricsGapConfig.minGapMs] of it is left.
SyncedLyrics lyricsAfterCut(
  SyncedLyrics lyrics,
  int cutMs, {
  LyricsGapConfig gaps = const LyricsGapConfig(),
}) {
  if (cutMs <= 0) return lyrics;
  final lines = <LyricLine>[];
  for (final line in lyrics.lines) {
    final startMs = line.startMs - cutMs;
    final endMs = line.endMs == null ? null : line.endMs! - cutMs;
    if (endMs != null && endMs <= 0) continue;
    if (!line.isGap) {
      lines.add(
        LyricLine(
          startMs: startMs,
          endMs: endMs,
          text: line.text,
          translation: line.translation,
          words: [
            for (final word in line.words)
              LyricWord(text: word.text, startMs: word.startMs - cutMs, endMs: word.endMs - cutMs),
          ],
        ),
      );
    } else if (startMs >= 0 || endMs == null || endMs >= gaps.minGapMs) {
      lines.add(LyricLine.gap(startMs: math.max(0, startMs), endMs: endMs));
    }
  }
  final first = lines.firstOrNull;
  if (first != null && !first.isGap && first.startMs >= gaps.introMinMs) {
    lines.insert(0, LyricLine.gap(startMs: 0, endMs: first.startMs));
  }
  return SyncedLyrics(source: lyrics.source, lines: lines);
}
