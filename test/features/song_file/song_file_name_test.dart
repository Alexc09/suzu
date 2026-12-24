import 'dart:convert';

import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/song_file/song_file_name.dart';

SongFileNameRules rules({List<String> taken = const [], String extension = 'mp3'}) =>
    SongFileNameRules(extension: extension, taken: TakenFileNames(taken), editedWord: 'Edited');

int bytesOf(String fileName) => utf8.encode(fileName).length;

void main() {
  const family = '👨‍👩‍👧‍👦';
  const composedE = 'e\u0301';

  group('the filled-in name', () {
    const names = {
      'Paper Lanterns': 'Paper Lanterns (Edited)',
      '  Paper   Lanterns ': 'Paper Lanterns (Edited)',
      '紙の灯り': '紙の灯り (Edited)',
      '종이 등불': '종이 등불 (Edited)',
      'Party 🎉$family': 'Party 🎉$family (Edited)',
      'Caf$composedE': 'Caf$composedE (Edited)',
      'AC/DC: "Live" <Take*2>?': 'AC DC Live Take 2 (Edited)',
      r'one\two|three': 'one two three (Edited)',
      'Line one\nline\ttwo\x00\x7f': 'Line one line two (Edited)',
      '...And So It Begins': 'And So It Begins (Edited)',
      ' . .hidden': 'hidden (Edited)',
      'Wait...': 'Wait... (Edited)',
      'broken \ud83c half': 'broken half (Edited)',
      'Paper Lanterns (Edited)': 'Paper Lanterns (Edited 2)',
      'Paper Lanterns (Edited 2)': 'Paper Lanterns (Edited 3)',
      r'/\:*?"<>|': '(Edited)',
      '???': '(Edited)',
      '...': '(Edited)',
      '   ': '(Edited)',
      '': '(Edited)',
    };
    for (final MapEntry(key: title, value: name) in names.entries) {
      test('${jsonEncode(title)} gives $name', () {
        expect(rules().startName(title), name);
      });
    }

    test('goes on counting past every taken name, whatever its case', () {
      expect(
        rules(
          taken: ['PAPER LANTERNS (EDITED).MP3', 'paper lanterns (edited 2).mp3'],
        ).startName('Paper Lanterns'),
        'Paper Lanterns (Edited 3)',
      );
    });

    test('another ending, or the song itself, does not take the name', () {
      expect(
        rules(
          taken: ['Paper Lanterns (Edited).flac', 'Paper Lanterns.mp3'],
        ).startName('Paper Lanterns'),
        'Paper Lanterns (Edited)',
      );
    });

    test('a title without a usable sign is counted too', () {
      expect(rules(taken: ['(Edited).mp3']).startName('???'), '(Edited 2)');
    });

    test('a title of 300 characters keeps 108', () {
      expect(rules().startName('a' * 300), '${'a' * 108} (Edited)');
      expect(
        rules(taken: ['${'a' * 108} (Edited).mp3']).startName('a' * 300),
        '${'a' * 108} (Edited 2)',
      );
    });

    test('no space is left where the title is cut', () {
      expect(rules().startName('${'a' * 107} bcd'), '${'a' * 107} (Edited)');
    });

    for (final (what, character) in [
      ('Japanese', '灯'),
      ('emoji', '🎉'),
      ('joined emoji', family),
      ('letters with a separate accent', composedE),
      ('flags', '🇯🇵'),
    ]) {
      test('300 $what are cut between two of them, and every name can be saved', () {
        final title = character * 300;
        final taken = <String>[];
        for (var i = 0; i < 12; i++) {
          final at = rules(taken: taken, extension: 'flac');
          final name = at.startName(title);
          expect(at.problemOf(name), isNull);
          final base = name.substring(0, name.lastIndexOf(' ('));
          expect(base.characters.toSet(), {character});
          expect(bytesOf('$name.flac'), lessThanOrEqualTo(songFileNameMaxBytes));
          // It is as long as it can be: one more would be too much.
          final longer = '$character$name';
          expect(
            longer.characters.length > songFileNameMaxCharacters ||
                bytesOf('$longer.flac') > songFileNameMaxBytes ||
                base.characters.length == songFileTitleMaxCharacters,
            isTrue,
          );
          taken.add('$name.flac');
        }
      });
    }

    test('one character that is longer than a whole name is left out', () {
      expect(rules().startName('e${'\u0301' * 200}'), '(Edited)');
    });
  });

  group('the next free name', () {
    test('counts up the edited number, or puts a number behind', () {
      expect(rules().freeNameAfter('Song (Edited)'), 'Song (Edited 2)');
      expect(rules().freeNameAfter('Song (Edited 7)'), 'Song (Edited 8)');
      expect(rules().freeNameAfter('(Edited)'), '(Edited 2)');
      expect(rules().freeNameAfter('Song'), 'Song 2');
      expect(rules().freeNameAfter('Song (Live)'), 'Song (Live) 2');
      expect(rules(taken: ['song 2.mp3']).freeNameAfter('Song'), 'Song 3');
    });

    test('a number too long to count is a part of the name', () {
      final name = 'Song (Edited ${'9' * 30})';
      expect(rules().freeNameAfter(name), '$name 2');
    });

    test('stays within both limits', () {
      expect(rules().freeNameAfter('b' * 120), '${'b' * 118} 2');
      expect(rules().problemOf(rules().freeNameAfter('灯' * 83)), isNull);
    });

    test('follows the word of the language', () {
      const german = SongFileNameRules(
        extension: 'mp3',
        taken: TakenFileNames.none(),
        editedWord: 'Neu (1.0)',
      );
      expect(german.startName('Lied'), 'Lied (Neu (1.0))');
      expect(german.freeNameAfter('Lied (Neu (1.0))'), 'Lied (Neu (1.0) 2)');
    });
  });

  group('a typed name', () {
    test('that is fine has no problem', () {
      for (final name in ['Song', ' Song ', 'Song...', 'v1.2', '灯り', family, 'a' * 120]) {
        expect(rules().problemOf(name), isNull, reason: name);
      }
    });

    test('of only dots and spaces is empty', () {
      for (final name in ['', '   ', '.', '...', ' . . ', '\u3000']) {
        expect(rules().problemOf(name), isA<EmptySongFileName>(), reason: '"$name"');
      }
    });

    test('names each sign once, in order', () {
      final problem = rules().problemOf('a?b/c?:') as ForbiddenSignsInSongFileName;
      expect(problem.signs, ['?', '/', ':']);
      for (final sign in ['"', '*', '/', ':', '<', '>', '?', r'\', '|', '\n', '\x7f']) {
        final problem = rules().problemOf('a${sign}b') as ForbiddenSignsInSongFileName;
        expect(problem.signs, [sign]);
      }
    });

    test('with a dot in front would be hidden', () {
      expect(rules().problemOf('.song'), isA<HiddenSongFileName>());
      expect(rules().problemOf(' .song'), isA<HiddenSongFileName>());
    });

    test('is limited in characters as the user sees them', () {
      expect(rules().problemOf('a' * 121), isA<SongFileNameTooLong>());
      expect(rules().problemOf('a' * 300), isA<SongFileNameTooLong>());
      expect(rules().problemOf(composedE * 80), isNull);
    });

    test('is limited in bytes together with its ending', () {
      // 83 × 3 + ".mp3" = 253, one more = 256; ".flac" takes one byte more.
      expect(rules().problemOf('灯' * 83), isNull);
      expect(rules().problemOf('灯' * 84), isA<SongFileNameTooManyBytes>());
      expect(rules().problemOf('${'灯' * 83}ab'), isNull);
      expect(rules(extension: 'flac').problemOf('${'灯' * 83}ab'), isA<SongFileNameTooManyBytes>());
      expect(rules().problemOf(family * 11), isA<SongFileNameTooManyBytes>());
    });

    test('that is taken says which file it is and what is free', () {
      final problem =
          rules(taken: ['PAPER lanterns.mp3']).problemOf(' Paper Lanterns ') as SongFileNameTaken;
      expect(problem.fileName, 'Paper Lanterns.mp3');
      expect(problem.freeName, 'Paper Lanterns 2');
    });

    test('is put on one line', () {
      expect(SongFileNameRules.onOneLine('one\ntwo'), 'one two');
      expect(SongFileNameRules.onOneLine(family), family);
    });
  });

  test('a file can be added to the taken ones', () {
    final taken = TakenFileNames(['A.mp3']).plus('B.mp3');
    expect(
      [taken.contains('a.MP3'), taken.contains('b.mp3'), taken.contains('c.mp3')],
      [true, true, false],
    );
  });
}
