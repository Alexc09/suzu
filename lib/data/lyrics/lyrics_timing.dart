import 'lyrics_config.dart';
import 'lyrics_models.dart';

/// Pure timing rules of the lyrics view (design: tonal-nowplaying.js `idxAt`, `sync`, `center`;
/// spec §6.18). Positions are the song position in milliseconds.

/// The index of the current line: the last line that starts at or before [positionMs] plus
/// [KaraokeConfig.currentLineToleranceMs] (so a line seeked to with [seekTargetMs] is current
/// even while paused). Before the first line it is 0; with no lines it is -1. Gaps count as
/// lines.
int currentLineIndex(
  List<LyricLine> lines,
  int positionMs, {
  KaraokeConfig karaoke = const KaraokeConfig(),
}) {
  if (lines.isEmpty) return -1;
  final shiftedMs = positionMs + karaoke.currentLineToleranceMs;
  // Binary search for the last start <= shiftedMs (lines are sorted by start).
  var low = 0;
  var high = lines.length - 1;
  var found = 0;
  while (low <= high) {
    final middle = (low + high) >> 1;
    if (lines[middle].startMs <= shiftedMs) {
      found = middle;
      low = middle + 1;
    } else {
      high = middle - 1;
    }
  }
  return found;
}

/// How much of [word] is sung at [positionMs], 0 to 1: (now − start) / (end − start).
/// A word with no length is full once it starts.
double wordFill(LyricWord word, int positionMs) =>
    _fraction(positionMs, word.startMs, word.endMs);

/// How much of an instrumental [gap] has passed at [positionMs], 0 to 1. A gap without an end
/// (the last one) runs to [songDurationMs]; it stays at 0 while that is not known (0).
double gapProgress(LyricLine gap, int positionMs, {required int songDurationMs}) {
  final endMs = gap.endMs ?? songDurationMs;
  return endMs <= 0 ? 0 : _fraction(positionMs, gap.startMs, endMs);
}

/// Where to seek when the user taps [line]: [KaraokeConfig.seekLeadMs] before a sung line, so
/// its first word is heard from the start; a gap's own start.
int seekTargetMs(LyricLine line, {KaraokeConfig karaoke = const KaraokeConfig()}) {
  if (line.isGap) return line.startMs;
  final targetMs = line.startMs - karaoke.seekLeadMs;
  return targetMs < 0 ? 0 : targetMs;
}

/// Whether the view should follow the song at [nowMs], given the user last scrolled it at
/// [lastUserScrollMs] (null: never). Both on the same clock.
bool isFollowingSong(
  int nowMs,
  int? lastUserScrollMs, {
  KaraokeConfig karaoke = const KaraokeConfig(),
}) =>
    lastUserScrollMs == null || nowMs - lastUserScrollMs >= karaoke.followPauseMs;

/// The scroll offset that puts a line's centre at [KaraokeConfig.currentLinePosition] of the
/// view's height; never below 0.
double followScrollOffset({
  required double lineTop,
  required double lineHeight,
  required double viewHeight,
  KaraokeConfig karaoke = const KaraokeConfig(),
}) {
  final offset = lineTop + lineHeight / 2 - viewHeight * karaoke.currentLinePosition;
  return offset < 0 ? 0 : offset;
}

double _fraction(int positionMs, int startMs, int endMs) {
  if (endMs <= startMs) return positionMs >= startMs ? 1 : 0;
  final fraction = (positionMs - startMs) / (endMs - startMs);
  return fraction.clamp(0.0, 1.0);
}
