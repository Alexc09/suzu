import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lyrics_config.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';
import 'package:music_player/data/lyrics/lyrics_timing.dart';

void main() {
  const lines = [
    LyricLine.gap(startMs: 0, endMs: 10000),
    LyricLine(startMs: 10000, endMs: 14000, text: 'First line'),
    LyricLine(startMs: 14000, endMs: 20000, text: 'Second line'),
    LyricLine.gap(startMs: 20000),
  ];

  group('currentLineIndex', () {
    test('is the last line started, with the 60 ms tolerance', () {
      expect(currentLineIndex(lines, 0), 0);
      expect(currentLineIndex(lines, 9939), 0);
      expect(currentLineIndex(lines, 9940), 1);
      expect(currentLineIndex(lines, 13999), 2);
      expect(currentLineIndex(lines, 99999), 3);
    });

    test('a line seeked to by tapping it is current while paused', () {
      final target = seekTargetMs(lines[2]);
      expect(target, 13950);
      expect(currentLineIndex(lines, target), 2);
    });

    test('before the first line it is 0; with no lines -1', () {
      const late = [LyricLine(startMs: 5000, text: 'Late')];
      expect(currentLineIndex(late, 0), 0);
      expect(currentLineIndex(const [], 0), -1);
    });
  });

  test('wordFill = (now − start) / (end − start), clamped to 0..1', () {
    const word = LyricWord(text: 'tea', startMs: 1000, endMs: 1400);
    expect(wordFill(word, 900), 0);
    expect(wordFill(word, 1100), closeTo(0.25, 1e-9));
    expect(wordFill(word, 2000), 1);
    const instant = LyricWord(text: 'oh', startMs: 1000, endMs: 1000);
    expect(wordFill(instant, 999), 0);
    expect(wordFill(instant, 1000), 1);
  });

  test('gapProgress runs to the gap end, or the song end for the last gap', () {
    expect(gapProgress(lines[0], 2500, songDurationMs: 30000), closeTo(0.25, 1e-9));
    expect(gapProgress(lines[3], 25000, songDurationMs: 30000), closeTo(0.5, 1e-9));
    expect(gapProgress(lines[3], 40000, songDurationMs: 30000), 1);
    expect(gapProgress(lines[3], 25000, songDurationMs: 0), 0, reason: 'the length is not known');
  });

  test('seekTargetMs: 50 ms early for a line, a gap at its start, never below 0', () {
    expect(seekTargetMs(lines[1]), 9950);
    expect(seekTargetMs(lines[0]), 0);
    expect(seekTargetMs(const LyricLine(startMs: 20, text: 'x')), 0);
    expect(seekTargetMs(lines[1], karaoke: const KaraokeConfig(seekLeadMs: 200)), 9800);
  });

  test('auto-follow pauses 3.5 s after the user scrolls', () {
    expect(isFollowingSong(10000, null), isTrue);
    expect(isFollowingSong(10000, 7000), isFalse);
    expect(isFollowingSong(10500, 7000), isTrue);
  });

  test('followScrollOffset puts the line centre at 42% of the view', () {
    expect(followScrollOffset(lineTop: 1000, lineHeight: 40, viewHeight: 500), 1020 - 210);
    expect(followScrollOffset(lineTop: 10, lineHeight: 40, viewHeight: 500), 0);
  });
}
