import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/trim_song/waveform_bars.dart';
import 'package:music_player/platform/trim_service.dart';

void main() {
  WaveformBars barsOf(List<int> levels, {double blockMs = 25}) => WaveformBars(
    TrimWaveformLevels(
      levels: Uint8List.fromList(levels),
      blockMs: blockMs,
      durationMs: (levels.length * blockMs).round(),
    ),
  );

  test('bars are at least 3 dp apart at every zoom, and 5 dp wide at most', () {
    final bars = barsOf(List.filled(155000, 200));
    for (final spanMs in [5000.0, 60000.0, 3600000.0]) {
      final shown = bars.between(fromMs: 0, spanMs: spanMs, width: 312).toList();
      expect(shown.length, lessThanOrEqualTo(105));
      expect(shown[1].x - shown[0].x, greaterThanOrEqualTo(WaveformBars.minStepDp));
      expect(shown.first.width, lessThanOrEqualTo(5));
    }
  });

  test('scrolling moves the bars and never changes them', () {
    final bars = barsOf([for (var i = 0; i < 4000; i++) (i * 37) % 256]);
    final before = bars.between(fromMs: 10000, spanMs: 5000, width: 300).toList();
    // 1 s later is 60 dp further left, and 20 slices of 50 ms fewer at the left side.
    final after = bars.between(fromMs: 11000, spanMs: 5000, width: 300).toList();
    for (var i = 0; i < 20; i++) {
      expect(after[i].level, before[i + 20].level);
      expect(after[i].x, closeTo(before[i + 20].x - 60, 0.001));
    }
  });

  test('a coarser slice is between its average and its loudest', () {
    final bars = barsOf([for (var i = 0; i < 32; i++) i.isEven ? 200 : 0], blockMs: 1);
    // 32 blocks in 48 dp: 1.5 dp each, so the slices of two blocks are drawn.
    final shown = bars.between(fromMs: 0, spanMs: 32, width: 48).toList();
    expect(shown, hasLength(16));
    expect(shown.first.level, closeTo(150 / 255, 0.001));
  });

  test('a song without blocks or a waveform without width draws nothing', () {
    expect(barsOf([]).between(fromMs: 0, spanMs: 1000, width: 300), isEmpty);
    expect(barsOf([1]).between(fromMs: 0, spanMs: 1000, width: 0), isEmpty);
  });
}
