import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/word_times_check.dart';

/// Made-up LRC with one line per start time.
String lrc(List<int> startsMs) => [
  for (final startMs in startsMs)
    '[00:${(startMs ~/ 1000).toString().padLeft(2, '0')}'
        '.${(startMs % 1000).toString().padLeft(3, '0')}]la',
].join('\n');

/// Ten lines, 5 s apart.
final lineStarts = [for (var i = 0; i < 10; i++) 1000 + i * 5000];

/// [lineStarts] with the first [count] moved by [byMs].
String moved(int count, {required int byMs}) =>
    lrc([for (final (i, start) in lineStarts.indexed) i < count ? start + byMs : start]);

bool agrees(String wordSynced, String? lineSynced) => wordTimesAgreeWithLineTimes(
  wordSynced,
  lineSynced,
  maxDifferenceMs: 500,
  maxFarLinesShare: 0.2,
);

void main() {
  test('starts within the allowed difference agree, either way; 1 ms more does not', () {
    expect(agrees(moved(10, byMs: 500), lrc(lineStarts)), isTrue);
    expect(agrees(moved(10, byMs: -500), lrc(lineStarts)), isTrue);
    expect(agrees(moved(10, byMs: 501), lrc(lineStarts)), isFalse);
  });

  test('the allowed share of far lines still agrees; one line more does not', () {
    expect(agrees(moved(2, byMs: 2000), lrc(lineStarts)), isTrue);
    expect(agrees(moved(3, byMs: 2000), lrc(lineStarts)), isFalse);
  });

  test('without usable line times there is nothing to disagree with', () {
    expect(agrees(lrc(lineStarts), null), isTrue);
    expect(agrees(lrc(lineStarts), ''), isTrue);
    expect(agrees(lrc(lineStarts), 'la la without times'), isTrue);
  });

  test('gaps count on neither side', () {
    // The line-timed text has an empty line (a gap) where the word-timed one has its line.
    expect(agrees('[00:20.00]la', '[00:10.00]la\n[00:20.00]\n[00:30.00]la'), isFalse);
    // One sung line of two is far; the gap near no line changes nothing.
    expect(agrees('[00:20.00]la\n[00:25.00]\n[00:35.00]la', '[00:20.00]la'), isFalse);
  });
}
