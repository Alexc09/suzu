import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/now_playing/lyrics/lyrics_position.dart';

const Duration _frame = Duration(milliseconds: 16);

const Duration _updatePeriod = Duration(milliseconds: 500);

/// Plays from time 0 and shows a frame every 16 ms up to [until]. The view starts from 10 s; the
/// player is at [truthMs] at each moment and says so every 500 ms, from 500 ms on.
List<int> _follow(
  FollowedPosition followed, {
  required Duration until,
  required double Function(Duration at) truthMs,
  double speed = 1,
}) {
  followed
    ..update(positionMs: 10000, isPlaying: true, at: Duration.zero, durationMs: 200000, songId: 1)
    ..positionAt(Duration.zero, speed: speed);
  var nextUpdate = _updatePeriod;
  final shown = <int>[];
  for (var now = _frame; now <= until; now += _frame) {
    if (nextUpdate <= now) {
      followed.update(
        positionMs: truthMs(nextUpdate).round(),
        isPlaying: true,
        at: nextUpdate,
        durationMs: 200000,
        songId: 1,
      );
      nextUpdate += _updatePeriod;
    }
    shown.add(followed.positionAt(now, speed: speed));
  }
  return shown;
}

/// How far the shown position moved on each frame.
List<int> _steps(List<int> shown) => [
  for (var index = 1; index < shown.length; index++) shown[index] - shown[index - 1],
];

double _ms(Duration at) => at.inMicroseconds / 1000;

void main() {
  test('without corrections it moves on at the pace of the frames', () {
    final shown = _follow(
      FollowedPosition(),
      until: const Duration(seconds: 2),
      truthMs: (at) => 10000 + _ms(at),
    );
    expect(_steps(shown), everyElement(16));
  });

  test('right after play, a small correction is closed over a few frames, without a jump', () {
    // The player is 60 ms further on than the view started from.
    final shown = _follow(
      FollowedPosition(),
      until: const Duration(seconds: 2),
      truthMs: (at) => 10060 + _ms(at),
    );
    expect(_steps(shown), everyElement(inInclusiveRange(16, 16 + 8)));
    expect(shown.last, closeTo(10060 + 2000, 2));
  });

  test('right after play it never moves backwards, even when the player is behind', () {
    // 300 ms behind: the view slows down until it is back with the player.
    final shown = _follow(
      FollowedPosition(),
      until: const Duration(seconds: 3),
      truthMs: (at) => 9700 + _ms(at),
    );
    expect(_steps(shown), everyElement(inInclusiveRange(8, 16))); // at least half the pace
    expect(shown.last, closeTo(9700 + 2992, 2)); // the last frame is at 2992 ms
  });

  test('at 0.85× it moves at that speed and corrects at that pace', () {
    final shown = _follow(
      FollowedPosition(),
      until: const Duration(seconds: 2),
      truthMs: (at) => 9970 + _ms(at) * 0.85,
      speed: 0.85,
    );
    expect(shown[29], closeTo(10408, 1)); // 480 ms × 0.85 on, before the first update
    expect(_steps(shown), everyElement(inInclusiveRange(7, 14))); // 13.6 ms a frame, at least half
    expect(shown.last, closeTo(9970 + 1700, 2));
  });

  group('after play has settled, the player\'s report wanders and the view keeps an even pace', () {
    /// The frame index at [at].
    int frameAt(Duration at) => at.inMicroseconds ~/ _frame.inMicroseconds - 1;

    test('a jump ahead of 60 ms is spread over seconds', () {
      final shown = _follow(
        FollowedPosition(),
        until: const Duration(seconds: 40),
        truthMs: (at) => 10000 + _ms(at) + (at >= const Duration(seconds: 5) ? 60 : 0),
      );
      expect(_steps(shown), everyElement(inInclusiveRange(15, 17))); // 16 ms ± 1.5%
      expect(shown[frameAt(const Duration(seconds: 6))], closeTo(10000 + 6000, 10));
      expect(shown.last, closeTo(10060 + 40000, 5));
    });

    test('a fall back of 230 ms is spread over seconds, never backwards', () {
      final shown = _follow(
        FollowedPosition(),
        until: const Duration(seconds: 60),
        truthMs: (at) => 10000 + _ms(at) - (at >= const Duration(seconds: 5) ? 230 : 0),
      );
      expect(_steps(shown), everyElement(inInclusiveRange(15, 17)));
      // A second on it has closed at most 1.5% of a second of the 230 ms.
      expect(shown[frameAt(const Duration(seconds: 6))], closeTo(10000 + 6000, 16));
      expect(shown.last, closeTo(9770 + 60000, 5));
    });

    test('a difference over the limit jumps at once', () {
      final shown = _follow(
        FollowedPosition(),
        until: const Duration(seconds: 6),
        truthMs: (at) => 10000 + _ms(at) + (at >= const Duration(seconds: 5) ? 400 : 0),
      );
      // The report at 5 s is taken on the frame at 5008 ms.
      expect(shown[frameAt(const Duration(milliseconds: 5008))], 10400 + 5008);
    });

    test('a speed change jumps to the last report at the new speed', () {
      final followed = FollowedPosition();
      _follow(
        followed,
        until: const Duration(milliseconds: 5008),
        truthMs: (at) => 10000 + _ms(at),
      );
      // The last report said 15000 at 5000 ms; at 1.5× from the next frame on.
      expect(followed.positionAt(const Duration(milliseconds: 5024), speed: 1.5), 15036);
      expect(followed.positionAt(const Duration(milliseconds: 5040), speed: 1.5), 15060);
    });
  });

  /// Plays from 10 s at time 0, shown up to 480 ms.
  FollowedPosition playing() => FollowedPosition()
    ..update(positionMs: 10000, isPlaying: true, at: Duration.zero, durationMs: 200000, songId: 1)
    ..positionAt(Duration.zero)
    ..positionAt(const Duration(milliseconds: 480));

  test('a seek elsewhere jumps at once', () {
    final followed = playing();
    followed.update(
      positionMs: 60000,
      isPlaying: true,
      at: const Duration(milliseconds: 480),
      durationMs: 200000,
      songId: 1,
    );
    expect(followed.positionAt(const Duration(milliseconds: 496)), 60016);
    followed.update(
      positionMs: 3000,
      isPlaying: true,
      at: const Duration(milliseconds: 496),
      durationMs: 200000,
      songId: 1,
    );
    expect(followed.positionAt(const Duration(milliseconds: 512)), 3016);
  });

  test("a seek from the view, a pause and another song show the player's position at once", () {
    final followed = playing();
    followed.jumpTo(10300, const Duration(milliseconds: 480));
    expect(followed.positionAt(const Duration(milliseconds: 496)), 10316);

    followed.update(
      positionMs: 10290,
      isPlaying: false,
      at: const Duration(milliseconds: 496),
      durationMs: 200000,
      songId: 1,
    );
    expect(followed.positionAt(const Duration(milliseconds: 512)), 10290);
    expect(followed.positionAt(const Duration(seconds: 5)), 10290);

    followed.update(positionMs: 10290, isPlaying: true, at: const Duration(seconds: 5), songId: 1);
    followed.positionAt(const Duration(seconds: 5));
    followed.update(
      positionMs: 10400,
      isPlaying: true,
      at: const Duration(milliseconds: 5016),
      durationMs: 90000,
      songId: 2,
    );
    expect(followed.positionAt(const Duration(milliseconds: 5016)), 10400);
  });

  test('never past the end of the song', () {
    final followed = FollowedPosition()
      ..update(positionMs: 89900, isPlaying: true, at: Duration.zero, durationMs: 90000, songId: 1);
    followed.positionAt(Duration.zero);
    expect(followed.positionAt(const Duration(milliseconds: 400)), 90000);
  });

  group('positionReadTime', () {
    test('places the read time on the ticker clock', () {
      expect(
        positionReadTime(
          lastFrame: const Duration(seconds: 3),
          lastFrameStampUs: 50000000,
          positionReadAtUs: 50000000 - 40000,
        ),
        const Duration(milliseconds: 2960),
      );
    });

    test('without both stamps, or with clocks that do not match, it is the last frame', () {
      const lastFrame = Duration(seconds: 3);
      expect(positionReadTime(lastFrame: lastFrame, positionReadAtUs: 1), lastFrame);
      expect(positionReadTime(lastFrame: lastFrame, lastFrameStampUs: 1), lastFrame);
      expect(
        positionReadTime(lastFrame: lastFrame, lastFrameStampUs: 50000000, positionReadAtUs: 1),
        lastFrame,
      );
    });
  });
}
