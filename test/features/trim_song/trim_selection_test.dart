import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/trim_song/trim_selection.dart';

void main() {
  const song = TrimSelection.whole(200000);

  test('the handles keep at least 1 s between them and stay inside the song', () {
    expect(song.isChanged, isFalse);
    final moved = song.withStart(5000).withEnd(9000);
    expect((moved.startMs, moved.endMs, moved.keptMs, moved.isChanged), (5000, 9000, 4000, true));
    expect(moved.withStart(8500).startMs, 8000);
    expect(moved.withEnd(5200).endMs, 6000);
    expect(song.withStart(-300).startMs, 0);
    expect(song.withEnd(250000).endMs, 200000);
  });

  test('a song shorter than 1 s can not be cut', () {
    const short = TrimSelection.whole(700);
    expect(short.withStart(200).startMs, 0);
    expect(short.withEnd(300).endMs, 700);
    expect(short.isChanged, isFalse);
  });

  test('previews: the kept part, and the last 5 s before the end handle', () {
    final moved = song.withStart(2000).withEnd(60000);
    expect(moved.previewFromStart, (fromMs: 2000, toMs: 60000));
    expect(moved.previewLast(5), (fromMs: 55000, toMs: 60000));
    expect(song.withStart(10000).withEnd(13000).previewLast(5), (fromMs: 10000, toMs: 13000));
  });

  test('times show tenths', () {
    expect(formatTrimTime(0), '0:00.0');
    expect(formatTrimTime(1549), '0:01.5');
    expect(formatTrimTime(200000), '3:20.0');
    expect(formatTrimTime(3725300), '1:02:05.3');
  });
}
