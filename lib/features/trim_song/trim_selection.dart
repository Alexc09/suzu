import 'dart:math' as math;

/// The shortest part the user may keep (user decision 2026-12-06: "Don't allow a kept part
/// shorter than 1 s").
const int trimMinKeptMs = 1000;

/// "Play the last 5 s" before the end handle (user's wording, 2026-12-06).
const int trimPreviewLastSeconds = 5;

/// The fine-adjust steps: ±0.1 s and ±1 s.
const int trimSmallStepMs = 100;
const int trimBigStepMs = 1000;

/// Which part of a song the user keeps: from [startMs] to [endMs] of a [durationMs] long song.
/// The handles never cross and always keep at least [trimMinKeptMs] between them.
class TrimSelection {
  const TrimSelection({required this.durationMs, required this.startMs, required this.endMs});

  /// The whole song: nothing cut yet.
  const TrimSelection.whole(this.durationMs) : startMs = 0, endMs = durationMs;

  final int durationMs;
  final int startMs;
  final int endMs;

  int get keptMs => endMs - startMs;

  /// Whether a handle moved, so there is something to save.
  bool get isChanged => startMs > 0 || endMs < durationMs;

  TrimSelection withStart(int ms) => TrimSelection(
    durationMs: durationMs,
    startMs: ms.clamp(0, math.max(0, endMs - trimMinKeptMs)),
    endMs: endMs,
  );

  TrimSelection withEnd(int ms) => TrimSelection(
    durationMs: durationMs,
    startMs: startMs,
    endMs: ms.clamp(math.min(durationMs, startMs + trimMinKeptMs), durationMs),
  );

  /// "Play from start": the kept part from the start handle.
  ({int fromMs, int toMs}) get previewFromStart => (fromMs: startMs, toMs: endMs);

  /// "Play the last 5 s": the seconds just before the end handle (all of a shorter kept part).
  ({int fromMs, int toMs}) get previewLast =>
      (fromMs: math.max(startMs, endMs - trimPreviewLastSeconds * 1000), toMs: endMs);

  @override
  bool operator ==(Object other) =>
      other is TrimSelection &&
      other.durationMs == durationMs &&
      other.startMs == startMs &&
      other.endMs == endMs;

  @override
  int get hashCode => Object.hash(durationMs, startMs, endMs);
}

/// A trim time with tenths, as the page shows it: "0:01.5", "3:20.0", "1:02:05.3".
String formatTrimTime(int ms) {
  final tenths = math.max(0, ms) ~/ 100;
  final totalSeconds = tenths ~/ 10;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  final clock = hours > 0
      ? '$hours:${minutes.toString().padLeft(2, '0')}:$seconds'
      : '$minutes:$seconds';
  return '$clock.${tenths % 10}';
}
