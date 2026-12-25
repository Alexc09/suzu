import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lrc_parser.dart';
import 'package:music_player/data/lyrics/lrclib_record.dart';
import 'package:music_player/data/lyrics/lyrics_limits.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';
import 'package:music_player/data/lyrics/lyrics_text_parser.dart';
import 'package:music_player/data/lyrics/plain_lyrics_parser.dart';
import 'package:music_player/data/lyrics/sylt_parser.dart';
import 'package:music_player/platform/song_lyrics_service.dart';

/// Crafted lyrics: every text a song file or LRCLIB can hold is read quickly, or not at all.
/// Every lyric here is made up.
const Duration _generous = Duration(seconds: 2);

SongLyrics? _read(String text) {
  final watch = Stopwatch()..start();
  final lyrics = parseLyricsText(text, source: LyricsSource.lrcFile);
  expect(watch.elapsed, lessThan(_generous));
  printOnFailure('${watch.elapsedMilliseconds} ms');
  return lyrics;
}

SyncedLyrics? _lrc(String text) => parseLrc(text, source: LyricsSource.lrcFile);

PlainLyrics? _plain(String text) => parsePlainLyrics(text, source: LyricsSource.lrcFile);

/// [unit] repeated up to the longest text that is read.
String _filled(String unit) => unit * (maxLyricsLength ~/ unit.length);

/// `[m:ss.xxx]` for each of the first [count] milliseconds.
String _times(int count) => [
  for (var ms = 0; ms < count; ms++)
    '[${ms ~/ 60000}:${ms ~/ 1000 % 60}.${'${ms % 1000}'.padLeft(3, '0')}]',
].join();

void main() {
  group('many tags on one line are read quickly', () {
    test('tags that hold no time', () {
      final tags = _filled('[a:]');
      expect(_read(tags), isA<PlainLyrics>());
      expect(_lrc('${tags.substring(8)}[0:1]x')!.lines.single.text, 'x');
    });

    test('one time again and again', () {
      final lyrics = _read('${_filled('[0:1]').substring(5)}x')! as SyncedLyrics;
      expect(lyrics.lines.single.text, 'x');
    });

    test('ever other times', () {
      expect(_read('${_times(maxLyricsLength ~/ 11)}x'), isA<PlainLyrics>());
    });
  });

  group('a line sung at many times', () {
    test('with many words is not written out', () {
      expect(_lrc('${_times(3000)}${'<0:1>a' * 5000}'), isNull);
    });

    test('with a long text is not written out', () {
      expect(_lrc('${_times(maxTimedLines)}${'a' * maxLyricLineLength}'), isNull);
    });

    test('counts together with the other lines', () {
      final line = '${_times(100)}${'<0:1>a' * 100}\n';
      expect(_lrc(line * (maxTimedWords ~/ 10000)), isNotNull);
      expect(_lrc(line * (maxTimedWords ~/ 10000 + 1)), isNull);
    });
  });

  test('as many timed lines as the lyrics page can show, and no more', () {
    expect(_lrc('[0:1]x\n' * maxTimedLines), isNotNull);
    expect(_lrc('[0:1]x\n' * (maxTimedLines + 1)), isNull);
  });

  test('a text over the longest is no lyrics, with and without times', () {
    final fits = '[0:1]x\n${' ' * (maxLyricsLength - 7)}';
    expect(_lrc(fits), isNotNull);
    expect(_lrc('$fits '), isNull);
    expect(_plain(fits.replaceFirst('[0:1]', 'made ')), isNotNull);
    expect(_plain('${fits.replaceFirst('[0:1]', 'made ')} '), isNull);
  });

  test('a record from LRCLIB with a text over the longest keeps its other lyrics', () {
    final record = LrclibRecord.fromJson({
      'id': 11,
      'syncedLyrics': '[0:1]made up\n',
      'plainLyrics': 'x' * (maxLyricsLength + 1),
    })!;
    expect(record.plainLyrics, isNull);
    expect(record.syncedLyrics, isNotNull);
  });

  group('a very long line', () {
    test('without times becomes several, cut at spaces', () {
      final text = 'made up ' * 2000;
      final lines = _plain(text)!.lines;
      expect(lines.length, greaterThan(1));
      expect(lines.every((line) => line.length <= maxLyricLineLength), isTrue);
      expect(lines.join(' '), text.trim());
    });

    test('without spaces is cut between characters', () {
      final text = 'x${'😀' * (maxLyricLineLength * 2)}';
      final lines = _plain(text)!.lines;
      expect(lines.join(), text);
      expect(lines.every((line) => line.length <= maxLyricLineLength), isTrue);
      expect(lines.every((line) => !line.runes.any((rune) => rune >> 11 == 0x1B)), isTrue);
    });

    test('of spaces in the middle leaves no empty lines', () {
      expect(_plain('made${' ' * (maxLyricLineLength * 3)}up')!.lines, ['made', 'up']);
    });

    test('as long as the limit stays whole', () {
      expect(_plain('x' * maxLyricLineLength)!.lines, hasLength(1));
      expect(_lrc('[0:1]${'x' * maxLyricLineLength}')!.lines, hasLength(1));
      expect(_lrc('[0:1]${'x' * (maxLyricLineLength + 1)}'), isNull);
    });
  });

  group('synced lyrics in the tags', () {
    test('with too many entries are none', () {
      List<TimedLyricText> words(int count) => [
        for (var i = 0; i < count; i++)
          TimedLyricText(startMs: i, text: i % 10 == 0 ? '\nla' : ' la'),
      ];
      expect(parseSylt(words(maxSyltEntries)), isNotNull);
      expect(parseSylt(words(maxSyltEntries + 1)), isNull);
    });

    test('with a line that is too long are none', () {
      expect(parseSylt([TimedLyricText(startMs: 0, text: 'x' * (maxLyricLineLength + 1))]), isNull);
    });
  });
}
