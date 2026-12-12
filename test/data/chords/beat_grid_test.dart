import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/beat_grid.dart';

Duration ms(num value) => Duration(microseconds: (value * 1000).round());

/// A beat every [beatMs] from [startMs] up to [endMs].
List<Duration> steady(double beatMs, {double startMs = 400, double endMs = 60000}) => [
  for (var at = startMs; at < endMs; at += beatMs) ms(at),
];

List<double> gapsOf(List<Duration> grid, double fromMs, double toMs) => [
  for (var i = 1; i < grid.length; i++)
    if (grid[i - 1] >= ms(fromMs) && grid[i] <= ms(toMs))
      (grid[i] - grid[i - 1]).inMicroseconds / 1000,
];

void main() {
  const beat = 400.0;
  const songLength = Duration(seconds: 60);

  test('a beat lost by the tracker for a few beats comes back, and the beats after stay', () {
    // Beats 51 to 57 (20.4 s to 22.8 s) were found as 6 longer gaps instead of 7: 7/6 of a beat each.
    final lost = [
      for (final at in steady(beat))
        if (at <= ms(20400) || at >= ms(23200)) at,
      for (var k = 1; k < 6; k++) ms(20400 + 2800 * k / 6),
    ]..sort();
    final grid = beatGrid(lost, songLength);
    expect(gapsOf(grid, 20000, 24000), everyElement(closeTo(beat, 1)));
    expect(grid, containsAll(steady(beat).where((at) => at >= ms(23200))));
    expect(grid.length, beatGrid(steady(beat), songLength).length);
  });

  test('a beat found too many for a few beats goes', () {
    // 8 shorter gaps where 7 beats are.
    final extra = [
      for (final at in steady(beat))
        if (at <= ms(20400) || at >= ms(23200)) at,
      for (var k = 1; k < 8; k++) ms(20400 + 2800 * k / 8),
    ]..sort();
    final grid = beatGrid(extra, songLength);
    expect(gapsOf(grid, 20000, 24000), everyElement(closeTo(beat, 1)));
    expect(grid.length, beatGrid(steady(beat), songLength).length);
  });

  test('a real change of tempo stays as it is', () {
    // 150 a minute, then slower and slower over 6 beats, then 120 a minute.
    final beats = <Duration>[];
    var at = 400.0;
    for (var i = 0; i < 60; i++) {
      beats.add(ms(at));
      at += i < 40 ? 400 : (i < 46 ? 400 + (i - 39) * 15 : 500);
    }
    expect(beatGrid(beats, ms(at + 1000)).sublist(1, beats.length + 1), beats);
  });

  test('steady beats stay as they are', () {
    final beats = steady(beat);
    expect(beatGrid(beats, songLength).sublist(1, beats.length + 1), beats);
  });
}
