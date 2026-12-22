import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';
import 'package:music_player/data/lyrics/plain_lyrics_parser.dart';
import 'package:music_player/data/lyrics/sylt_parser.dart';
import 'package:music_player/platform/song_lyrics_service.dart';

// Every lyric below is made up for these tests.
void main() {
  group('SYLT', () {
    test('one entry per line: sorted, line breaks stripped, embedded-tag source', () {
      final lyrics = parseSylt(const [
        TimedLyricText(startMs: 3000, text: '\nSecond cup of tea'),
        TimedLyricText(startMs: 1000, text: 'First cup of tea'),
      ])!;
      expect([for (final l in lyrics.lines) l.text], ['First cup of tea', 'Second cup of tea']);
      expect(lyrics.lines.first.endMs, 3000);
      expect(lyrics.source, LyricsSource.embeddedTag);
      expect(lyrics.hasWordTiming, isFalse);
    });

    test('word entries joined into lines at each line break, with word timings', () {
      final lyrics = parseSylt(const [
        TimedLyricText(startMs: 1000, text: 'Moon'),
        TimedLyricText(startMs: 1400, text: ' over'),
        TimedLyricText(startMs: 1900, text: ' the bay'),
        TimedLyricText(startMs: 3000, text: '\nTide'),
        TimedLyricText(startMs: 3500, text: ' comes in'),
      ])!;
      expect([for (final l in lyrics.lines) l.text], ['Moon over the bay', 'Tide comes in']);
      expect(lyrics.lines.first.words, const [
        LyricWord(text: 'Moon', startMs: 1000, endMs: 1400),
        LyricWord(text: ' over', startMs: 1400, endMs: 1900),
        LyricWord(text: ' the bay', startMs: 1900, endMs: 3000),
      ]);
      expect(lyrics.lines.last.words.first.text, 'Tide');
      expect(lyrics.hasWordTiming, isTrue);
    });

    test('every line of a long song stays before its translation at the same time', () {
      const lineCount = 40;
      final lyrics = parseSylt([
        for (var i = 0; i < lineCount; i++) ...[
          TimedLyricText(startMs: 1000 + i * 3000, text: 'line $i'),
          TimedLyricText(startMs: 1000 + i * 3000, text: 'translation $i'),
        ],
      ])!;
      expect(
        [for (final l in lyrics.lines) (l.text, l.translation)],
        [for (var i = 0; i < lineCount; i++) ('line $i', 'translation $i')],
      );
    });

    test('nothing usable gives null', () {
      expect(parseSylt(const []), isNull);
      expect(parseSylt(const [TimedLyricText(startMs: 0, text: '\n  ')]), isNull);
      expect(parseSylt(const [TimedLyricText(startMs: -5, text: 'Before the song')]), isNull);
    });
  });

  group('plain text', () {
    test('trims lines, keeps one verse break, drops blank ends', () {
      final lyrics = parsePlainLyrics(
        '\n\n  Verse one, line one  \nVerse one, line two\n\n\n\nVerse two\n\n',
        source: LyricsSource.embeddedTag,
      )!;
      expect(lyrics.lines, ['Verse one, line one', 'Verse one, line two', '', 'Verse two']);
      expect(lyrics.isSynced, isFalse);
      expect(lyrics.hasWordTiming, isFalse);
    });

    test('blank text gives null', () {
      expect(parsePlainLyrics('', source: LyricsSource.lrclib), isNull);
      expect(parsePlainLyrics(' \r\n\t\n', source: LyricsSource.lrclib), isNull);
    });
  });
}
