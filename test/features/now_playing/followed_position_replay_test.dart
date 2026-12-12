// Replays the player reports measured on a Galaxy S23 Ultra (release build, a song at 116 bpm,
// 2026-12-12) through [FollowedPosition], frame by frame at 120 Hz, and times the chord table's
// beat box: each beat must last one beat, give or take a frame.

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/now_playing/lyrics/lyrics_position.dart';

/// Each report: (position in ms, when it was read in µs after the first report). Every 500 ms;
/// the position jumps ahead 30-75 ms every 3 s and falls back 185-235 ms every 15 s or so.
const List<(int, int)> _reports = [
  (2501, 0),
  (2687, 500959),
  (3188, 1002135),
  (3689, 1503154),
  (4190, 2003614),
  (4690, 2504046),
  (5191, 3005182),
  (5755, 3505809),
  (6255, 4006462),
  (6756, 4506673),
  (7256, 5007324),
  (7757, 5507831),
  (8257, 6008403),
  (8817, 6508337),
  (9318, 7009098),
  (9819, 7509684),
  (10320, 8011266),
  (10821, 8511845),
  (11321, 9012323),
  (11587, 9512540),
  (12087, 10013237),
  (12587, 10513440),
  (13087, 11013333),
  (13588, 11514103),
  (14089, 12014693),
  (14635, 12515378),
  (15136, 13015961),
  (15637, 13516641),
  (16137, 14016775),
  (16637, 14517414),
  (17138, 15018040),
  (17706, 15518358),
  (18207, 16018787),
  (18708, 16519550),
  (19208, 17019502),
  (19708, 17519788),
  (20209, 18021313),
  (20742, 18521997),
  (21242, 19022361),
  (21743, 19522893),
  (22244, 20024096),
  (22745, 20524719),
  (23246, 21026218),
  (23783, 21526262),
  (24283, 22026088),
  (24783, 22526404),
  (25284, 23026692),
  (25784, 23527451),
  (26284, 24027388),
  (26826, 24528202),
  (27327, 25028700),
  (27828, 25529876),
  (28328, 26030176),
  (28829, 26531065),
  (29330, 27031815),
  (29647, 27532472),
  (30148, 28033294),
  (30649, 28534031),
  (31150, 29034883),
  (31650, 29535341),
  (32151, 30035593),
  (32712, 30535173),
  (33213, 31036020),
  (33714, 31536735),
  (34214, 32037462),
  (34715, 32537962),
  (35216, 33038503),
  (35792, 33538544),
  (36292, 34038835),
  (36793, 34540359),
  (37294, 35040505),
  (37794, 35540666),
  (38294, 36041010),
  (38847, 36541697),
  (39347, 37041966),
  (39848, 37542750),
  (40349, 38044046),
  (40850, 38544919),
  (41351, 39046152),
  (41630, 39546406),
  (42131, 40047059),
  (42632, 40547889),
  (43133, 41049209),
  (43634, 41549908),
  (44135, 42050477),
  (44686, 42550777),
];

/// The song's beats: the first at 2455 ms, then one every 517.247 ms (116 bpm).
const double _firstBeatMs = 2455;
const double _beatMs = 517.247;

/// One frame at 120 Hz.
const Duration _frame = Duration(microseconds: 8333);

/// How long each beat box showed, in ms, in the order shown (the first and the last left out:
/// they are cut off by the start and end of the replay).
List<int> boxLengthsMs(
  int Function(Duration now) showAt,
  void Function(int positionMs, Duration at) report,
) {
  final lastReportAt = Duration(microseconds: _reports.last.$2);
  var nextReport = 0;
  int? beat;
  Duration? beatStart;
  final lengths = <int>[];
  for (var now = Duration.zero; now <= lastReportAt + _frame; now += _frame) {
    while (nextReport < _reports.length && Duration(microseconds: _reports[nextReport].$2) <= now) {
      report(_reports[nextReport].$1, Duration(microseconds: _reports[nextReport].$2));
      nextReport++;
    }
    final shownBeat = ((showAt(now) - _firstBeatMs) / _beatMs).floor();
    if (shownBeat != beat) {
      if (beatStart != null) lengths.add((now - beatStart).inMilliseconds);
      beat = shownBeat;
      beatStart = now;
    }
  }
  return lengths.skip(1).toList();
}

/// The straight line at 1× through the reports after the first: the steady clock they scatter
/// around (their mean distance from it is 0).
double _lineMsAt(Duration now) {
  final offsets = [for (final (positionMs, atUs) in _reports.skip(1)) positionMs - atUs / 1000];
  return offsets.reduce((a, b) => a + b) / offsets.length + now.inMicroseconds / 1000;
}

void main() {
  late List<int> lengths;
  var worstFromLineMs = 0.0;
  var worstFromReportMs = 0.0;

  setUpAll(() {
    final followed = FollowedPosition();
    lengths = boxLengthsMs(
      (now) {
        final shownMs = followed.positionAt(now);
        if (now >= const Duration(seconds: 3)) {
          final fromLineMs = (shownMs - _lineMsAt(now)).abs();
          if (fromLineMs > worstFromLineMs) worstFromLineMs = fromLineMs;
        }
        return shownMs;
      },
      (positionMs, at) {
        final fromReportMs = (followed.positionAt(at) - positionMs).abs().toDouble();
        if (at >= const Duration(seconds: 3) && fromReportMs > worstFromReportMs) {
          worstFromReportMs = fromReportMs;
        }
        followed.update(
          positionMs: positionMs,
          isPlaying: true,
          at: at,
          durationMs: 200000,
          songId: 1,
        );
      },
    );
  });

  test('after play has settled, every beat box lasts one beat, give or take a frame', () {
    expect(lengths.length, greaterThan(75));
    // The player's first report after play is 315 ms ahead of the rest: the first box waits for
    // the music instead of going back.
    expect(lengths.first, greaterThan(517));
    expect(lengths.skip(2), everyElement(inInclusiveRange(517 - 9, 517 + 9)));
  });

  test('it stays with the steady clock the reports scatter around', () {
    expect(worstFromLineMs, lessThan(40));
    // Within a report's own scatter, so after play it never had to jump.
    expect(worstFromReportMs, lessThan(maxEasedCorrection.inMilliseconds));
  });
}
