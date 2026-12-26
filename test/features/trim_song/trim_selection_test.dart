import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/trim_song/trim_selection.dart';

void main() {
  const song = TrimSelection.whole(200000, stepMs: 100);

  TrimSelection kept(int startMs, int endMs, {TrimSelection of = song}) =>
      of.withEdge(TrimEdge.end, endMs.toDouble()).withEdge(TrimEdge.start, startMs.toDouble());

  test('the handles keep at least 1 s between them and stay inside the song', () {
    expect(song.isChanged, isFalse);
    final moved = kept(5000, 9000);
    expect((moved.startMs, moved.endMs, moved.keptMs, moved.isChanged), (5000, 9000, 4000, true));
    expect(moved.withEdge(TrimEdge.start, 8500).startMs, 8000);
    expect(moved.withEdge(TrimEdge.end, 5200).endMs, 6000);
    expect(song.withEdge(TrimEdge.start, -300).startMs, 0);
    expect(song.withEdge(TrimEdge.end, 250000).endMs, 200000);
  });

  test('a song shorter than 1 s can not be cut', () {
    const short = TrimSelection.whole(700, stepMs: 100);
    expect(short.withEdge(TrimEdge.start, 200).startMs, 0);
    expect(short.withEdge(TrimEdge.end, 300).endMs, 700);
    expect(short.isChanged, isFalse);
  });

  test('handles stand on steps of 0.1 s; the last step is the end of the song', () {
    const uneven = TrimSelection.whole(196437, stepMs: 100);
    expect(uneven.withEdge(TrimEdge.start, 12345).startMs, 12300);
    expect(uneven.withEdge(TrimEdge.end, 196337).endMs, 196300);
    expect(uneven.withEdge(TrimEdge.end, 196380).endMs, 196437);
    // The start stays on a step and 1 s away from the uneven end.
    expect(uneven.withEdge(TrimEdge.start, 196437).startMs, 195400);
  });

  test('moving the kept part keeps its length and stops at both ends of the song', () {
    final part = kept(20000, 60000);
    final later = part.movedBy(5040);
    expect((later.startMs, later.endMs), (25000, 65000));
    final first = part.movedBy(-90000);
    expect((first.startMs, first.endMs), (0, 40000));
    final last = part.movedBy(500000);
    expect((last.startMs, last.endMs), (160000, 200000));

    const uneven = TrimSelection.whole(196437, stepMs: 100);
    final toTheEnd = kept(20000, 60000, of: uneven).movedBy(500000);
    expect((toTheEnd.startMs, toTheEnd.endMs), (156400, 196437));
    final back = toTheEnd.movedBy(-1000);
    expect((back.startMs, back.endMs), (155400, 195400));
  });

  test('the last seconds start at the start handle when less is kept', () {
    expect(kept(2000, 60000).lastSecondsFromMs(3), 57000);
    expect(kept(10000, 12000).lastSecondsFromMs(3), 10000);
  });

  test('times show tenths', () {
    expect(formatTrimTime(0, 'en'), '0:00.0');
    expect(formatTrimTime(1549, 'en'), '0:01.5');
    expect(formatTrimTime(200000, 'en'), '3:20.0');
    expect(formatTrimTime(3725300, 'en'), '1:02:05.3');
    // The language's own sign, as on the buttons beside it.
    for (final MapEntry(key: language, value: time) in const {
      'de': '0:01,5',
      'es': '0:01,5',
      'fr': '0:01,5',
      'id': '0:01,5',
      'pt': '0:01,5',
      'ru': '0:01,5', //
      'hi': '0:01.5', 'ja': '0:01.5', 'ko': '0:01.5', 'zh': '0:01.5',
    }.entries) {
      expect(formatTrimTime(1549, language), time, reason: language);
    }
  });
}
