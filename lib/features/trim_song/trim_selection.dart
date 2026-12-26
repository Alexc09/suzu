import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/format/decimal_sign.dart';

/// The shortest part the user may keep (user decision 2026-12-06: "Don't allow a kept part
/// shorter than 1 s").
const int trimMinKeptMs = 1000;

/// The two ends of the kept part, each with a handle.
enum TrimEdge { start, end }

/// Which part of a song the user keeps: from [startMs] to [endMs] of a [durationMs] long song.
/// The handles never cross, always keep at least [trimMinKeptMs] between them and stand on steps
/// of [stepMs], so the times shown are the times cut. The last step stands for the song's very
/// end, so a song of 3:16.437 can be kept to its end.
@immutable
class TrimSelection {
  const TrimSelection({
    required this.durationMs,
    required this.startMs,
    required this.endMs,
    required this.stepMs,
  });

  /// The whole song: nothing cut yet.
  const TrimSelection.whole(this.durationMs, {required this.stepMs})
    : startMs = 0,
      endMs = durationMs;

  final int durationMs;
  final int startMs;
  final int endMs;
  final int stepMs;

  int get keptMs => endMs - startMs;

  /// Whether a handle moved, so there is something to save.
  bool get isChanged => startMs > 0 || endMs < durationMs;

  int msOf(TrimEdge edge) => edge == TrimEdge.start ? startMs : endMs;

  bool contains(double ms) => ms >= startMs && ms <= endMs;

  TrimSelection withEdge(TrimEdge edge, double ms) => switch (edge) {
    TrimEdge.start => _with(startMs: _nearestStep(ms).clamp(0, _latestStart), endMs: endMs),
    TrimEdge.end => _with(startMs: startMs, endMs: _endAt(math.max(_nearestStep(ms), _firstEnd))),
  };

  /// Both handles moved by [deltaMs], keeping the length, as far as the song goes.
  TrimSelection movedBy(double deltaMs) {
    final lengthMs = _stepBefore(endMs) - startMs;
    final latestStart = math.max(0, _stepBefore(durationMs) - lengthMs);
    final movedStart = _nearestStep(startMs + deltaMs).clamp(0, latestStart);
    return _with(startMs: movedStart, endMs: _endAt(movedStart + lengthMs));
  }

  /// "Play the last 3 s" starts here: [seconds] before the end handle, or at the start handle
  /// when less than that is kept.
  int lastSecondsFromMs(int seconds) =>
      math.max(startMs, endMs - seconds * Duration.millisecondsPerSecond);

  int get _latestStart => math.max(0, _stepBefore(endMs - trimMinKeptMs));

  int get _firstEnd => ((startMs + trimMinKeptMs) / stepMs).ceil() * stepMs;

  int _endAt(int ms) => ms >= _stepBefore(durationMs) ? durationMs : ms;

  int _nearestStep(double ms) => (ms / stepMs).round() * stepMs;

  int _stepBefore(int ms) => (ms / stepMs).floor() * stepMs;

  TrimSelection _with({required int startMs, required int endMs}) =>
      TrimSelection(durationMs: durationMs, startMs: startMs, endMs: endMs, stepMs: stepMs);

  @override
  bool operator ==(Object other) =>
      other is TrimSelection &&
      other.durationMs == durationMs &&
      other.startMs == startMs &&
      other.endMs == endMs &&
      other.stepMs == stepMs;

  @override
  int get hashCode => Object.hash(durationMs, startMs, endMs, stepMs);
}

/// A trim time with tenths, as the page shows it: "0:01.5", "3:20.0", "1:02:05.3"; in German "0:01,5".
String formatTrimTime(num ms, String localeName) {
  final tenths = math.max(0, ms) ~/ 100;
  final totalSeconds = tenths ~/ 10;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  final clock = hours > 0
      ? '$hours:${minutes.toString().padLeft(2, '0')}:$seconds'
      : '$minutes:$seconds';
  return '$clock${decimalSign(localeName)}${tenths % 10}';
}
