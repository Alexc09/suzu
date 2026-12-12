import 'dart:math';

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

/// [grid] has the beats of [heard], each at most [toleranceMs] away.
void expectNear(List<Duration> grid, List<Duration> heard, double toleranceMs) {
  expect(grid.length, heard.length);
  for (final (i, at) in heard.indexed) {
    expect(
      (grid[i] - at).inMicroseconds.abs() / 1000,
      lessThanOrEqualTo(toleranceMs),
      reason: 'beat $i',
    );
  }
}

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

  /// Every beat of [grid] but the first and the last lasts the same.
  void expectSteady(List<Duration> grid, double beatMs) {
    expect(gapsOf(grid, 0, 1e9).sublist(1, grid.length - 2), everyElement(closeTo(beatMs, 0.5)));
  }

  test('a steady song gets one tempo from its start to its end, also where no beat was heard', () {
    // Heard from 3 s to 50 s, each beat up to 15 ms early or late.
    final random = Random(1);
    final heard = [
      for (final at in steady(beat, startMs: 3000, endMs: 50000))
        at + ms(random.nextDouble() * 30 - 15),
    ];
    final grid = beatGrid(heard, songLength);
    expectSteady(grid, beat);
    expect(grid.first, Duration.zero);
    expect(grid[1], lessThan(ms(1.5 * beat)));
    expect(grid.last, songLength);
    expect(songLength - grid[grid.length - 2], lessThan(ms(1.5 * beat)));
    for (final at in heard) {
      expect(
        grid.map((time) => (time - at).abs()).reduce((a, b) => a < b ? a : b),
        lessThan(ms(20)),
      );
    }
  });

  test('a lost beat and a few beats placed badly do not change the steady tempo', () {
    final heard = [
      for (final (i, at) in steady(beat).indexed)
        if (i != 70) i % 75 == 25 ? at + ms(120) : at,
    ];
    final grid = beatGrid(heard, songLength);
    expectSteady(grid, beat);
    expect(grid.length, beatGrid(steady(beat), songLength).length);
  });

  test('a free start and a slower ending keep their beats as heard, the middle is steady', () {
    // The tracker finds its way in over the first 4 beats, 160 to 70 ms early; the last 10 beats get slower and slower.
    final beats = <Duration>[
      for (final (i, at) in steady(beat, endMs: 56000).indexed) i < 4 ? at - ms(160 - 30 * i) : at,
    ];
    for (var i = 1; i <= 10; i++) {
      beats.add(beats.last + ms(beat + 50 + 10 * i));
    }
    final grid = beatGrid(beats, ms(61000));
    expect(grid.sublist(1, 5), beats.sublist(0, 4));
    expect(grid.sublist(grid.length - 11, grid.length - 1), beats.sublist(beats.length - 10));
    expectSteady(grid.sublist(5, grid.length - 11), beat);
  });

  test('a song that slowly gets faster keeps the beats as heard', () {
    // 120 a minute at the start, 126 at the end, as a band playing live.
    final beats = <Duration>[];
    for (var at = 400.0; at < 120000; at += 500 - 24 * at / 120000) {
      beats.add(ms(at));
    }
    expectNear(beatGrid(beats, ms(121000)).sublist(1, beats.length + 1), beats, 1);
  });

  test('a very short song or one with few beats keeps the beats as heard', () {
    final short = steady(beat, startMs: 400, endMs: 4000);
    expect(beatGrid(short, ms(4200)).sublist(1, short.length + 1), short);
    final few = [ms(5000), ms(5400), ms(5800)];
    expect(beatGrid(few, songLength), containsAll(few));
  });

  test('a real change of tempo stays as it is', () {
    // 150 a minute, then slower and slower over 6 beats, then 120 a minute.
    final beats = <Duration>[];
    var at = 400.0;
    for (var i = 0; i < 60; i++) {
      beats.add(ms(at));
      at += i < 40 ? 400 : (i < 46 ? 400 + (i - 39) * 15 : 500);
    }
    final grid = beatGrid(beats, ms(at + 1000));
    // Where the tempo bends, a beat moves a little towards the tempo around it.
    expectNear(grid.sublist(1, beats.length + 1), beats, 15);
    expect(gapsOf(grid, 0, 14000).skip(1), everyElement(closeTo(400, 1)));
    expect(gapsOf(grid, 22000, at - 400), everyElement(closeTo(500, 1)));
  });

  test('steady beats stay as they are', () {
    final beats = steady(beat);
    expect(beatGrid(beats, songLength).sublist(1, beats.length + 1), beats);
  });

  /// The share of the gaps of [grid] between [fromMs] and [toMs] that differ from the gap before by
  /// more than 5 %: a box that goes fast, then slow.
  double unevenShare(List<Duration> grid, double fromMs, double toMs) {
    final gaps = gapsOf(grid, fromMs, toMs);
    var uneven = 0;
    for (var i = 1; i < gaps.length; i++) {
      if ((gaps[i] - gaps[i - 1]).abs() > 0.05 * gaps[i]) uneven++;
    }
    return uneven / (gaps.length - 1);
  }

  /// 120 a minute at the start, 126 at the end, each beat up to [jitterMs] early or late.
  List<Duration> driftingBeats({double jitterMs = 0, int seed = 2}) {
    final random = Random(seed);
    return [
      for (var at = 400.0; at < 120000; at += 500 - 24 * at / 120000)
        ms(at + random.nextDouble() * 2 * jitterMs - jitterMs),
    ];
  }

  test('a drifting song whose beats the tracker placed unevenly steps evenly, on the music', () {
    final even = driftingBeats();
    final heard = driftingBeats(jitterMs: 25);
    expect(unevenShare([Duration.zero, ...heard], 0, 121000), greaterThan(0.3));
    final grid = beatGrid(heard, ms(121000));
    expect(unevenShare(grid, 1000, 119000), lessThan(0.02));
    // It still follows the drift: never further from the real beats than the tracker was.
    expectNear(grid.sublist(1, even.length + 1), even, 25);
  });

  test('a tempo change stays sharp, and each side steps evenly', () {
    // 150 a minute, then at once 100 a minute, each beat up to 15 ms early or late.
    final random = Random(4);
    final beats = [
      for (var i = 0; i < 80; i++)
        ms(
          (i < 40 ? 400 + 400 * i : 400 + 400 * 40 + 600 * (i - 40)) +
              random.nextDouble() * 30 -
              15,
        ),
    ];
    final grid = beatGrid(beats, ms(41000));
    expect(gapsOf(grid, 1000, 15000), everyElement(closeTo(400, 12)));
    expect(gapsOf(grid, 20000, 39000), everyElement(closeTo(600, 12)));
    expect(grid.length, beats.length + 3);
  });

  test('in a slower part a lost beat is one beat again, not two short ones', () {
    // 150 a minute, then 90 a minute (gaps 1.67 times as long); one beat of the slow part was not heard.
    final beats = [
      for (var i = 0; i < 120; i++) ms(i < 60 ? 400 + 400 * i : 400 + 400 * 60 + 667 * (i - 60)),
    ]..removeAt(100);
    final grid = beatGrid(beats, ms(64600));
    expect(gapsOf(grid, 26000, 64000), everyElement(closeTo(667, 3)));
  });
}
