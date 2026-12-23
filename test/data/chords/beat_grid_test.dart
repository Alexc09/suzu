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

  /// [count] beats of [beatMs] each, from 400 ms on.
  List<Duration> beatsOf(int count, double beatMs) => [
    for (var i = 0; i < count; i++) ms(400 + beatMs * i),
  ];

  /// [beats] and after them one more beat for each of [gapsMs].
  List<Duration> followedBy(List<Duration> beats, Iterable<num> gapsMs) {
    final all = [...beats];
    for (final gap in gapsMs) {
      all.add(all.last + ms(gap));
    }
    return all;
  }

  /// [beats] played the other way round, in a song of [songLength].
  List<Duration> reversed(List<Duration> beats, Duration songLength) => [
    for (final at in beats.reversed) songLength - at,
  ];

  /// Beats half a beat late from each first to each second number, with [switchBeats] beats to get
  /// there and as many to get back.
  List<Duration> onOffBeats(List<(int, int)> parts, {required int switchBeats}) => [
    for (final (i, at) in beatsOf(400, beat).indexed)
      at +
          ms(
            beat /
                2 *
                [
                  for (final (from, to) in parts)
                    min((i - from) / switchBeats, (to - i) / switchBeats).clamp(0.0, 1.0),
                ].fold(0.0, max),
          ),
  ];

  group('one tempo from the first to the last beat, where the tracker', () {
    test('finds its way in over the first beats', () {
      final heard = [
        for (final (i, at) in beatsOf(140, beat).indexed) i < 4 ? at - ms(160 - 30 * i) : at,
      ];
      expectSteady(beatGrid(heard, songLength), beat);
    });

    test('falls into a tempo of its own at the start or the end', () {
      final heard = followedBy(beatsOf(200, beat), [
        for (var i = 0; i < 20; i++) i.isEven ? 462 : 470,
      ]);
      expectSteady(beatGrid(heard, heard.last + ms(300)), beat);
      final song = heard.last + ms(400);
      expectSteady(beatGrid(reversed(heard, song), song), beat);
    });

    test('wanders at the end', () {
      final heard = followedBy(beatsOf(300, beat), [
        for (var i = 0; i < 36; i++) beat * (1 + 0.2 * sin(2 * pi * i / 24)),
      ]);
      expectSteady(beatGrid(heard, heard.last + ms(300)), beat);
    });

    for (final (where, from, to) in [('start', 0, 40), ('middle', 90, 115), ('end', 160, 200)]) {
      test('takes the off-beats at the $where', () {
        final heard = [
          for (final (i, at) in beatsOf(200, beat).indexed)
            i >= from && i < to ? at + ms(beat / 2) : at,
        ];
        expectSteady(beatGrid(heard, ms(400 + 200 * beat)), beat);
      });
    }

    test('goes over to the off-beats for long parts, again and again', () {
      final heard = onOffBeats([(60, 140), (220, 300)], switchBeats: 6);
      expectSteady(beatGrid(heard, ms(400 + 400 * beat)), beat);
    });

    test('goes over to the off-beats and stays there to the end', () {
      final heard = onOffBeats([(230, 1000)], switchBeats: 6);
      expectSteady(beatGrid(heard, ms(400 + 400 * beat)), beat);
    });

    test('wanders in a break and comes back to the same beats', () {
      final heard = [
        for (final (i, at) in beatsOf(200, beat).indexed)
          i >= 90 && i < 110 ? at + ms(170 * sin(pi * (i - 90) / 20)) : at,
      ];
      expectSteady(beatGrid(heard, ms(400 + 200 * beat)), beat);
    });
  });

  group('the beats stay with the music', () {
    test('when the song slows down at the end; the beats before are steady', () {
      final heard = followedBy(beatsOf(140, beat), [
        for (var i = 1; i <= 10; i++) beat + 50 + 10 * i,
      ]);
      final grid = beatGrid(heard, heard.last + ms(500));
      expectNear(grid.sublist(1, heard.length + 1), heard, 15);
      expectSteady(grid.sublist(0, 140), beat);
    });

    test('in a slower part in the middle', () {
      final heard = followedBy(followedBy(beatsOf(100, beat), List.filled(50, 460)), [
        for (var i = 0; i < 100; i++) beat,
      ]);
      final grid = beatGrid(heard, heard.last + ms(beat));
      expectNear(grid.sublist(1, heard.length + 1), heard, 15);
    });

    for (final (name, gapMs, count) in [
      ('another tempo', 470.0, 40),
      ('half the tempo', 800.0, 20),
      // Not 200 ms: that is the limit of the shortest beat.
      ('about double the tempo', 210.0, 80),
    ]) {
      test('in a last part in $name', () {
        final heard = followedBy(beatsOf(200, beat), List.filled(count, gapMs));
        final grid = beatGrid(heard, heard.last + ms(gapMs));
        expectNear(grid.sublist(1, heard.length + 1), heard, 15);
      });
    }

    test('in a free start, before the song keeps time', () {
      final random = Random(5);
      final free = followedBy(
        [ms(400)],
        [for (var i = 0; i < 20; i++) beat * (0.9 + 0.5 * random.nextDouble())],
      );
      final heard = followedBy(free, List.filled(200, beat));
      final grid = beatGrid(heard, heard.last + ms(beat));
      expectNear(grid.sublist(1, heard.length + 1), heard, 60);
      expectSteady(grid.sublist(21), beat);
    });

    test('when a band slides half a beat away and back', () {
      final heard = onOffBeats([(150, 290)], switchBeats: 40);
      final grid = beatGrid(heard, ms(400 + 400 * beat));
      expectNear(grid.sublist(1, heard.length + 1), heard, 15);
    });

    test('when a band drifts slowly or plays a little around its tempo', () {
      final drift = followedBy([ms(400)], [for (var i = 0; i < 400; i++) 500 - 0.02 * i]);
      final wobble = followedBy(
        [ms(400)],
        [for (var i = 0; i < 400; i++) 500 * (1 + 0.01 * sin(2 * pi * i / 80))],
      );
      for (final heard in [drift, wobble]) {
        final grid = beatGrid(heard, heard.last + ms(500));
        expectNear(grid.sublist(1, heard.length + 1), heard, 8);
      }
    });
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
