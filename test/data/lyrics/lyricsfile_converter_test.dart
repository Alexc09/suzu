import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lrc_parser.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';
import 'package:music_player/data/lyrics/lyricsfile_converter.dart';

// Every lyric below is made up.

Map<String, Object?> timed(Object? text, Object? startMs, [Object? endMs]) => {
  'text': text,
  'start_ms': startMs,
  'end_ms': ?endMs,
};

Map<String, Object?> line(Object? text, Object? startMs, {Object? endMs, Object? words}) => {
  ...timed(text, startMs, endMs),
  'words': ?words,
};

/// JSON is valid YAML, so awkward text needs no YAML escaping here.
String lyricsfile(List<Object?> lines, {Object? version = '1.0', int? offsetMs}) => jsonEncode({
  'version': version,
  'metadata': {'title': 'Lanterns', 'artist': 'The Made Up Band', 'offset_ms': ?offsetMs},
  'lines': lines,
});

final goodLine = line('Paper boats', 1000, words: [timed('Paper ', 1000), timed('boats', 1500)]);

List<LyricLine> parsed(List<Object?> lines) => (parseLrc(
  lyricsfileToEnhancedLrc(lyricsfile(lines))!,
  source: LyricsSource.lrclib,
)!).lines;

void main() {
  test('word times, the line end and lines without words, from block YAML', () {
    const yaml = '''
version: '1.0'
metadata:
  title: Lanterns
  artist: The Made Up Band
lines:
- text: Paper boats
  start_ms: 1203
  end_ms: 2807
  words:
  - text: 'Paper '
    start_ms: 1203
  - text: boats
    start_ms: 1951
- text: along the river
  start_ms: 62045
  end_ms: 63000
plain: |
  Paper boats
''';
    expect(
      lyricsfileToEnhancedLrc(yaml),
      '[00:01.203]<00:01.203>Paper <00:01.951>boats<00:02.807>\n'
      '[01:02.045]along the river\n',
    );
  });

  test('Japanese words join without spaces and keep their times', () {
    final lines = parsed([
      line('紙の舟が', 1000, endMs: 2500, words: [
        timed('紙', 1000), timed('の', 1400), timed('舟', 1600), timed('が', 2100),
      ]),
    ]);
    expect(lines.single.text, '紙の舟が');
    expect(lines.single.words, const [
      LyricWord(text: '紙', startMs: 1000, endMs: 1400),
      LyricWord(text: 'の', startMs: 1400, endMs: 1600),
      LyricWord(text: '舟', startMs: 1600, endMs: 2100),
      LyricWord(text: 'が', startMs: 2100, endMs: 2500),
    ]);
  });

  group('null, so the record\'s other lyrics are used', () {
    final cases = <String, String>{
      'broken YAML': "version: '1.0'\nlines: [",
      'empty text': '',
      'not a map': '- one\n- two',
      'duplicate keys': "version: '1.0'\nversion: '1.0'\nlines: []",
      'another version': lyricsfile([goodLine], version: '1.1'),
      'a version that is a number': lyricsfile([goodLine], version: 1.0),
      'lines of the wrong type': "version: '1.0'\nlines: none",
      'no lines': lyricsfile([]),
      'no line with words': lyricsfile([line('Paper boats', 1000)]),
      'no line with usable words': lyricsfile([
        line('Paper boats', 1000, words: [timed('Other', 1000)]),
      ]),
      'a line that is not a map': lyricsfile([goodLine, 'text']),
      'a line without a text': lyricsfile([goodLine, line(null, 2000)]),
      'a line with a text start': lyricsfile([goodLine, line('River', '2000')]),
      'a line with a negative start': lyricsfile([goodLine, line('River', -1)]),
      'a line that starts too late for LRC': lyricsfile([goodLine, line('River', 60000000)]),
      'dashes nested so deeply that the parser overflows': '- ' * 100000,
      'a document that is too long': '${lyricsfile([goodLine])}${' ' * maxLyricsfileLength}',
    };
    for (final MapEntry(key: name, value: text) in cases.entries) {
      test(name, () => expect(lyricsfileToEnhancedLrc(text), isNull));
    }

    // Short documents that stand for hundreds of millions of words.
    final manyWords = [for (var i = 0; i < 4000; i++) '{text: a, start_ms: 1}'].join(',');
    for (final (name, lineText) in [('that fit', 'a' * 4000), ('that do not fit', 'b')]) {
      test('aliases that repeat words $name their line', () {
        final yaml = "version: '1.0'\nlines:\n"
            '- &line {text: $lineText, start_ms: 1, words: &words [$manyWords]}\n'
            '${'- {text: b, start_ms: 1, words: *words}\n' * 1000}'
            '${'- *line\n' * 10000}';
        expect(yaml.length, lessThan(maxLyricsfileLength));
        final watch = Stopwatch()..start();
        expect(lyricsfileToEnhancedLrc(yaml), isNull);
        expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
      });
    }
  });

  group('a line keeps its text but not its words', () {
    final cases = <String, Object?>{
      'when they give another text': [timed('Along ', 5000), timed('river', 5500)],
      'when one has no valid start': [timed('Along ', 5000), timed('the river', null)],
      'when one is not a map': ['Along the river'],
      'when they are not a list': 'Along the river',
      'when their times run backwards': [timed('Along ', 5500), timed('the river', 5000)],
    };
    for (final MapEntry(key: name, value: words) in cases.entries) {
      test(name, () {
        final lines = parsed([goodLine, line('Along the river', 5000, words: words)]);
        expect(lines.first.hasWordTiming, isTrue);
        expect(lines.last.text, 'Along the river');
        expect(lines.last.words, isEmpty);
      });
    }
  });

  group('words', () {
    test('listed out of order are put in time order', () {
      final lines = parsed([
        line('Paper boats', 1000, words: [timed('boats', 1500), timed('Paper ', 1000)]),
      ]);
      expect([for (final word in lines.single.words) word.text], ['Paper ', 'boats']);
    });

    test('spaces at the ends, blank words and empty words do no harm', () {
      final lines = parsed([
        line('Paper boats ', 1000, endMs: 2000, words: [
          timed(' ', 900), timed(' Paper', 1000), timed(' ', 1300), timed('', 1400),
          timed('boats ', 1500), timed(' ', 1800), timed('', 1900),
        ]),
      ]);
      expect(lines.single.words, const [
        LyricWord(text: 'Paper', startMs: 1000, endMs: 1300),
        LyricWord(text: ' ', startMs: 1300, endMs: 1500),
        LyricWord(text: 'boats', startMs: 1500, endMs: 2000),
      ]);
    });

    test('the last word\'s own end is used when the line has none', () {
      final lines = parsed([
        line('Paper boats', 1000, words: [timed('Paper ', 1000), timed('boats', 1500, 1900)]),
      ]);
      expect(lines.single.words.last.endMs, 1900);
    });

    test('a line end before the last word starts is ignored', () {
      final lines = parsed([
        line('Paper boats', 1000, endMs: 1200, words: [
          timed('Paper ', 1000), timed('boats', 1500),
        ]),
        line('River', 3000),
      ]);
      expect(lines.first.words.last.endMs, 3000);
    });
  });

  group('text that looks like LRC', () {
    test('times in the lyrics stay readable and are not taken for tags', () {
      final lines = parsed([
        line('At <00:12.50> sharp', 1000, words: [timed('At ', 1000), timed('<00:12.50> sharp', 1500)]),
        line('[03:45] on the clock', 3000),
        line('wait <00:99>', 5000),
      ]);
      expect([for (final line in lines) line.text], [
        'At (00:12.50) sharp', '(03:45) on the clock', 'wait (00:99)',
      ]);
      expect([for (final line in lines) line.startMs], [1000, 3000, 5000]);
      expect(lines.first.words, hasLength(2));
    });

    test('other brackets stay as written', () {
      final lines = parsed([
        goodLine,
        line('[Choir: all] <3 [offset:500]', 3000),
        line('[la] la', 5000, words: [timed('[la] ', 5000), timed('la', 5500)]),
      ]);
      expect(lines[1].text, '[Choir: all] <3 [offset:500]');
      expect(lines[2].text, '[la] la');
      expect(lines[2].startMs, 5000);
      expect(lines[2].words, hasLength(2));
    });

    test('line breaks inside a text become spaces', () {
      final lines = parsed([
        line('Paper\nboats\n', 1000, words: [timed('Paper\n', 1000), timed('boats', 1500)]),
        line('along\r\n[00:09.00]the river', 3000),
      ]);
      expect(lines, hasLength(2));
      expect(lines.first.text, 'Paper boats');
      expect(lines.first.words, hasLength(2));
      expect(lines.last.text, 'along (00:09.00)the river');
    });
  });

  group('lines', () {
    test('with the same start all stay lines, in file order, none a translation', () {
      final lines = parsed([
        goodLine,
        line('along', 1000, words: [timed('along', 1000)]),
        line('the river', 1000),
        line('', 1000),
        line('at night', 9000),
      ]);
      expect([for (final line in lines) (line.startMs, line.text)], [
        (1000, 'Paper boats'), (1001, 'along'), (1002, 'the river'), (9000, 'at night'),
      ]);
      expect(lines.every((line) => line.translation == null), isTrue);
      expect(lines[1].words.single.startMs, 1000);
    });

    test('listed out of order are put in time order', () {
      final lines = parsed([line('River', 3000), goodLine]);
      expect([for (final line in lines) line.text], ['Paper boats', 'River']);
    });

    test('a silence after a line end is a gap, but not while an earlier line is still sung', () {
      List<LyricLine> withFirstLineEnding(int endMs) => parsed([
        line('Paper', 1000, endMs: endMs, words: [timed('Paper', 1000)]),
        line('boats', 2000, endMs: 3000, words: [timed('boats', 2000)]),
        line('River', 10000),
      ]);
      expect([for (final line in withFirstLineEnding(2000)) line.isGap], [false, false, true, false]);
      expect([for (final line in withFirstLineEnding(10000)) line.isGap], [false, false, false]);
    });

    test('offset_ms is ignored', () {
      expect(
        lyricsfileToEnhancedLrc(lyricsfile([goodLine], offsetMs: 500)),
        lyricsfileToEnhancedLrc(lyricsfile([goodLine])),
      );
    });
  });
}
