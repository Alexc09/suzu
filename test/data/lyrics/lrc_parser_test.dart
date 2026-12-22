import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lrc_parser.dart';
import 'package:music_player/data/lyrics/lyrics_config.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';
import 'package:music_player/data/lyrics/lyrics_text_parser.dart';

// Every lyric below is made up for these tests.
SyncedLyrics? lrc(String text, {LyricsGapConfig gaps = const LyricsGapConfig()}) =>
    parseLrc(text, source: LyricsSource.lrcFile, gaps: gaps);

List<String> texts(SyncedLyrics lyrics) => [
  for (final line in lyrics.lines) line.isGap ? '<gap>' : line.text,
];

void main() {
  group('plain LRC', () {
    test('reads every time format and ignores metadata tags', () {
      final lyrics = lrc('''
[ar:Made Up Band]
[ti:Paper Boats]
[length: 03:10]
[00:01.5]Paper boats along the river
[00:03.25]Folded from a borrowed map
[00:05.125]Sailing past the sleepy harbour
[00:07]Nobody ever brings them back
''')!;
      expect([for (final l in lyrics.lines) l.startMs], [1500, 3250, 5125, 7000]);
      expect(texts(lyrics).first, 'Paper boats along the river');
      expect(lyrics.source, LyricsSource.lrcFile);
      expect(lyrics.isSynced, isTrue);
      expect(lyrics.hasWordTiming, isFalse);
      expect(lyrics.hasTranslation, isFalse);
    });

    test('each line ends where the next starts; the last has no end', () {
      final lyrics = lrc('[00:01.00]One lantern\n[00:03.00]Two lanterns\n')!;
      expect(lyrics.lines[0].endMs, 3000);
      expect(lyrics.lines[1].endMs, isNull);
    });

    test('several time tags on one line repeat it, and unsorted lines are sorted', () {
      final lyrics = lrc('''
[00:10.00]Second verse of the kettle song
[00:02.00][00:20.00]The kettle sings at seven
[00:06.00]Steam on the window glass
''')!;
      expect(texts(lyrics), [
        'The kettle sings at seven',
        'Steam on the window glass',
        'Second verse of the kettle song',
        'The kettle sings at seven',
      ]);
      expect([for (final l in lyrics.lines) l.startMs], [2000, 6000, 10000, 20000]);
    });

    test('[offset:+ms] makes lines come sooner, [offset:-ms] later, never below 0', () {
      expect(lrc('[offset:+500]\n[00:02.00]Early bird\n')!.lines.single.startMs, 1500);
      expect(lrc('[offset:-250]\n[00:02.00]Late bird\n')!.lines.single.startMs, 2250);
      expect(lrc('[offset:+5000]\n[00:02.00]Too early\n')!.lines.single.startMs, 0);
    });

    test('lines an offset moves before the start stay lines of their own, in order', () {
      const file = '[00:01.00]First\n[00:02.00]Second\n[00:02.50]Third\n[00:10.00]Fourth\n';
      final sooner = lrc('[offset:+3000]\n$file')!;
      expect(texts(sooner), ['First', 'Second', 'Third', 'Fourth']);
      expect(
        [for (final l in sooner.lines) (l.startMs, l.endMs)],
        [(0, 0), (0, 0), (0, 7000), (7000, null)],
      );
      expect(sooner.hasTranslation, isFalse);
      final later = lrc('[offset:-3000]\n$file')!;
      final sung = [
        for (final l in later.lines)
          if (!l.isGap) l.startMs,
      ];
      expect(sung, [4000, 5000, 5500, 13000]);
    });

    test('translations stay with their lines before the start, repeats too', () {
      final lyrics = lrc('''
[offset:+3000]
[00:01.00][00:20.00]Eins
[00:01.00][00:20.00]One
[00:02.00]Zwei
[00:02.00]Two
''')!;
      expect(
        [for (final l in lyrics.lines) (l.startMs, l.text, l.translation)],
        [(0, 'Eins', 'One'), (0, 'Zwei', 'Two'), (17000, 'Eins', 'One')],
      );
    });

    test('the same time twice before a line is one line, not its own translation', () {
      final line = lrc('[00:01.00][00:01.00]Once\n')!.lines.single;
      expect((line.text, line.translation), ('Once', null));
    });

    test('a bracketed word inside the text stays text', () {
      expect(lrc('[00:01.00][Chorus] Lanterns up\n')!.lines.single.text, '[Chorus] Lanterns up');
    });

    test('Windows line ends and a byte order mark are fine', () {
      final lyrics = lrc('﻿[00:01.00]Rain on tin\r\n[00:02.00]Rain on glass\r\n')!;
      expect(texts(lyrics), ['Rain on tin', 'Rain on glass']);
    });
  });

  group('translations', () {
    test('a second line with the same time is the translation of the first', () {
      final lyrics = lrc('''
[00:01.00]Les bateaux de papier
[00:01.00]The paper boats
[00:04.00]Sur la rivière
[00:04.00]On the river
[00:04.00]A third line with the same time is dropped
[00:07.00]Line without a translation
''')!;
      expect(texts(lyrics), [
        'Les bateaux de papier',
        'Sur la rivière',
        'Line without a translation',
      ]);
      expect(
        [for (final l in lyrics.lines) l.translation],
        ['The paper boats', 'On the river', null],
      );
      expect(lyrics.hasTranslation, isTrue);
    });

    test('translations given as a second block later in the file still pair up', () {
      final lyrics = lrc('''
[00:01.00]Erste Zeile
[00:04.00]Zweite Zeile
[00:01.00]First line
[00:04.00]Second line
''')!;
      expect([for (final l in lyrics.lines) l.translation], ['First line', 'Second line']);
    });
  });

  group('enhanced LRC word timing', () {
    test('reads word times, and a tag after the last word as the line end', () {
      final lyrics = lrc(
        '[00:01.00]<00:01.00>Paper <00:01.50>boats <00:02.20>drift<00:03.00>\n'
        '[00:05.00]<00:05.00>Gone <00:05.40>again\n',
      )!;
      final first = lyrics.lines.first;
      expect(first.text, 'Paper boats drift');
      expect(first.words, const [
        LyricWord(text: 'Paper ', startMs: 1000, endMs: 1500),
        LyricWord(text: 'boats ', startMs: 1500, endMs: 2200),
        LyricWord(text: 'drift', startMs: 2200, endMs: 3000),
      ]);
      expect(first.words.map((w) => w.text).join(), first.text);
      // No end tag and no next line: the last word ends at its own start (nothing says later).
      expect(
        lyrics.lines.last.words.last,
        const LyricWord(text: 'again', startMs: 5400, endMs: 5400),
      );
      expect(lyrics.hasWordTiming, isTrue);
    });

    test('a last word without an end tag ends where the next line starts', () {
      final lyrics = lrc('[00:01.00]<00:01.00>Hum <00:01.60>along\n[00:04.00]Next line\n')!;
      expect(lyrics.lines.first.words.last.endMs, 4000);
    });

    test('the offset moves word times too', () {
      final lyrics = lrc('[offset:+1000]\n[00:02.00]<00:02.00>Tick <00:02.50>tock<00:03.00>\n')!;
      expect(lyrics.lines.single.words.map((w) => w.startMs), [1000, 1500]);
      expect(lyrics.lines.single.words.last.endMs, 2000);
    });

    test('a repeated line fills word by word each time', () {
      for (final (tags, offset, moved) in [
        ('[00:10.00][01:10.00]', '', 0),
        ('[01:10.00][00:10.00]', '', 0),
        ('[00:10.00][01:10.00]', '[offset:+2000]\n', -2000),
        ('[00:10.00][01:10.00]', '[offset:-2000]\n', 2000),
      ]) {
        final lyrics = lrc(
          '$offset$tags<00:10.00>Hel<00:10.50>lo<00:11.00>\n${tags}Hallo\n',
          gaps: const LyricsGapConfig(introMinMs: 999999),
        )!;
        final sung = [
          for (final l in lyrics.lines)
            if (!l.isGap) l,
        ];
        expect([for (final l in sung) l.startMs], [10000 + moved, 70000 + moved]);
        for (final line in sung) {
          expect(line.translation, 'Hallo');
          expect(line.words, [
            LyricWord(text: 'Hel', startMs: line.startMs, endMs: line.startMs + 500),
            LyricWord(text: 'lo', startMs: line.startMs + 500, endMs: line.startMs + 1000),
          ]);
        }
      }
    });

    test('words timed for the second time of a repeated line fit the first too', () {
      final lyrics = lrc('[00:10.00][01:10.00]<01:09.90>Hel<01:10.50>lo\n')!;
      final sung = [
        for (final l in lyrics.lines)
          if (!l.isGap) l,
      ];
      expect([for (final l in sung) l.words.first.startMs], [9900, 69900]);
    });

    test('text before the first word tag drops the word timing but keeps the text', () {
      final line = lrc('[00:01.00]Oh <00:01.50>hello<00:02.00>\n')!.lines.single;
      expect(line.text, 'Oh hello');
      expect(line.words, isEmpty);
    });
  });

  group('instrumental gaps', () {
    const gaps = LyricsGapConfig(minGapMs: 4000, introMinMs: 4000);

    test('a late first line gets an intro gap from 0', () {
      final lyrics = lrc('[00:12.00]Finally singing\n[00:15.00]Still singing\n', gaps: gaps)!;
      expect(lyrics.lines.first, const LyricLine.gap(startMs: 0, endMs: 12000));
      expect(texts(lyrics), ['<gap>', 'Finally singing', 'Still singing']);
    });

    test('a long empty line is a gap; a short one is dropped; a last one runs to the end', () {
      final lyrics = lrc('''
[00:01.00]Verse one
[00:03.00]
[00:20.00]Verse two
[00:22.00]
[00:23.00]Verse two goes on
[00:25.00]
''', gaps: gaps)!;
      expect(texts(lyrics), ['Verse one', '<gap>', 'Verse two', 'Verse two goes on', '<gap>']);
      expect(lyrics.lines[0].endMs, 3000);
      expect(lyrics.lines[1], const LyricLine.gap(startMs: 3000, endMs: 20000));
      // The dropped short pause: the line simply lasts until the next one.
      expect(lyrics.lines[2].endMs, 22000);
      expect(lyrics.lines.last, const LyricLine.gap(startMs: 25000));
    });

    test('a long silence after a line with a known end becomes a gap', () {
      final lyrics = lrc(
        '[00:01.00]<00:01.00>Short <00:01.50>line<00:02.00>\n[00:30.00]Much later\n',
        gaps: gaps,
      )!;
      expect(texts(lyrics), ['Short line', '<gap>', 'Much later']);
      expect(lyrics.lines[0].endMs, 2000);
      expect(lyrics.lines[1], const LyricLine.gap(startMs: 2000, endMs: 30000));
    });

    test('gaps next to each other merge', () {
      final lyrics = lrc(
        '[00:01.00]<00:01.00>Hello<00:02.00>\n[00:10.00]\n[00:30.00]Back again\n',
        gaps: gaps,
      )!;
      expect(texts(lyrics), ['Hello', '<gap>', 'Back again']);
      expect(lyrics.lines[1], const LyricLine.gap(startMs: 2000, endMs: 30000));
    });
  });

  group('broken input never throws', () {
    for (final (name, text) in [
      ('empty', ''),
      ('only metadata', '[ar:Someone]\n[ti:Something]\n'),
      ('only empty timed lines', '[00:01.00]\n[00:02.00]   \n'),
      ('bad times', '[00:75.00]Sixty-five seconds\n[aa:bb]Nonsense\n[-00:01.00]Negative\n'),
      ('unclosed tags', '[00:01.00 Unclosed\n[00:0'),
      ('binary-looking', '\u0000\u0001[[[]]]<<>>'),
    ]) {
      test('$name gives null', () => expect(lrc(text), isNull));
    }

    test('an unclosed word tag is kept as text', () {
      expect(lrc('[00:01.00]<00:01.00 Hello\n')!.lines.single.text, '<00:01.00 Hello');
    });
  });

  group('parseLyricsText', () {
    test('LRC text gives synced lyrics', () {
      expect(parseLyricsText('[00:01.00]Hi', source: LyricsSource.lrcFile), isA<SyncedLyrics>());
    });

    test('text without times gives plain lyrics', () {
      final lyrics = parseLyricsText('Hi\nthere', source: LyricsSource.lrcFile);
      expect(lyrics, isA<PlainLyrics>());
      expect((lyrics! as PlainLyrics).lines, ['Hi', 'there']);
    });

    test('facts about the file are not lyrics; a part\'s name is', () {
      final lyrics = parseLyricsText(
        '[ti:Lanterns [Live]]\n[by:someone]\n[Chorus: Made Up Band]\nLanterns up',
        source: LyricsSource.lrcFile,
      );
      expect((lyrics! as PlainLyrics).lines, ['[Chorus: Made Up Band]', 'Lanterns up']);
      expect(parseLyricsText('[ti:Lanterns]\n[ar:X]', source: LyricsSource.lrcFile), isNull);
    });

    test('blank text gives null', () {
      expect(parseLyricsText('  \n ', source: LyricsSource.lrcFile), isNull);
    });
  });
}
