import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/fuzzy_search.dart';
import 'package:music_player/data/logic/search.dart';
import 'package:music_player/data/logic/search_fold.dart';
import 'package:music_player/data/logic/song_filter.dart';
import 'package:music_player/data/logic/song_sort.dart';
import 'package:music_player/data/logic/text_fold.dart';
import 'package:music_player/data/logic/file_match_key.dart';

// Letters and signs are written as escapes where one sign and two signs look the same.
const _acute = '\u0301';

LibrarySong _song(int id, String title) => LibrarySong(
  id: id,
  mediaStoreId: id,
  title: title,
  artist: 'A',
  album: 'B',
  durationMs: 1000,
  relativePath: 'Music/',
  dateAddedSec: 1,
  year: null,
);

void main() {
  final songs = [
    _song(1, 'Eagle'),
    _song(2, 'E${_acute}dith'),
    _song(3, 'Ezra'),
    _song(4, '\u00C9dith'),
  ];

  test('the name filter finds an accent stored as one sign or as two', () {
    for (final typed in ['edith', '\u00C9dith', 'e${_acute}dith']) {
      expect(
        [
          for (final song in songs)
            if (matchesName(song, typed)) song.id,
        ],
        [2, 4],
        reason: typed,
      );
    }
  });

  test('a title with its accent in two signs sorts like the plain letter', () {
    final order = [
      for (final entry in sortSongs(songs, const SongSortChoice.initial()))
        (entry as SongEntry).song.id,
    ];
    expect(order, [1, 2, 4, 3]);
  });

  test('Vietnamese, pinyin, Romanian and Turkish letters fold to plain ones', () {
    const plainByName = {
      'Hoạ Mưa': 'hoa mua',
      'Đường Về': 'duong ve',
      'Tiếng Việt': 'tieng viet',
      'Lǐ Bái': 'li bai',
      'Șapte Țări': 'sapte tari',
      'İstanbul': 'istanbul',
      'STRAẞE': 'strasse',
    };
    for (final MapEntry(key: name, value: plain) in plainByName.entries) {
      expect(foldForSearch(name), plain);
      expect(foldForMatching(name).text, plain);
    }
  });

  test('Search finds them by their plain letters, not as a typo', () {
    const titles = ['Hoạ Mưa', 'Lǐ Bái', 'İstanbul'];
    final index = FuzzySearchIndex([
      for (final title in titles)
        SearchDoc(
          kind: SearchKind.song,
          key: title,
          fields: [SearchField(title, SearchFieldRole.main)],
        ),
    ], const SearchTuning());
    for (final (i, typed) in ['mua', 'li', 'istanbul'].indexed) {
      final hit = index.search(typed).single;
      expect((hit.doc.key, hit.usedTypo), (titles[i], false));
    }
  });

  test('signs that change a letter of another script stay', () {
    const names = [
      '\u0939\u093F\u0928\u094D\u0926\u0940', // Hindi
      '\u0E17\u0E35\u0E48', // Thai
      '\u0628\u064E', // Arabic
      '\u05E9\u05C1', // Hebrew
      '\u0438\u0306', // Cyrillic й in two signs is not и
    ];
    for (final name in names) {
      expect(foldForSearch(name), name);
      expect(foldForSearch('Cafe$_acute $name'), 'cafe $name');
    }
  });

  // Each name whole and in parts, as a Mac stores it.
  const inParts = {
    '하늘': '\u1112\u1161\u1102\u1173\u11AF',
    'ガラス': 'カ\u3099ラス',
    'がっこう': 'か\u3099っこう',
    'パン': 'ハ\u309Aン',
  };

  test('Korean and Japanese letters stored in parts are the whole letters', () {
    for (final MapEntry(key: whole, value: parts) in inParts.entries) {
      expect(foldForSearch(parts), whole);
      expect(foldForSearch('Cafe$_acute $parts'), 'cafe $whole');
      expect(foldForMatching(parts).text, foldForMatching(whole).text);
      expect(matchesName(_song(1, parts), whole), isTrue, reason: 'filter');
      expect(matchesName(_song(1, whole), parts), isTrue, reason: 'filter');
    }
    expect(foldForSearch('か'), isNot(foldForSearch('か\u3099')));
    expect(matchesName(_song(1, 'か\u3099っこう'), 'か'), isFalse);
  });

  test('a Korean title in parts sorts next to the same title', () {
    final titles = ['가을', inParts['하늘']!, '나무', '호수', '하늘'];
    final sorted = sortSongs([
      for (final (i, title) in titles.indexed) _song(i, title),
    ], const SongSortChoice.initial());
    expect([for (final entry in sorted) (entry as SongEntry).song.id], [0, 2, 1, 4, 3]);
  });

  test('files that differ in a Vietnamese accent are never taken for each other', () {
    expect(fileMatchKey('Bạn.mp3'), isNot(fileMatchKey('Bán.mp3')));
    expect(fileMatchKey('Mưa.mp3'), isNot(fileMatchKey('Mua.mp3')));
  });

  test('a Korean file name matches the same name with its letters stored apart', () {
    // First and last syllable, with and without a final consonant.
    const pairs = {
      '\uD55C\uAE00.mp3': '\u1112\u1161\u11AB\u1100\u1173\u11AF.mp3',
      '\uAC00': '\u1100\u1161',
      '\uD7A3': '\u1112\u1175\u11C2',
    };
    for (final MapEntry(key: whole, value: apart) in pairs.entries) {
      expect(fileMatchKey(whole), fileMatchKey(apart));
    }
    expect(fileMatchKey('\uAC00'), isNot(fileMatchKey('\uAC01')));
  });

  test('decomposed and composed file names match', () {
    expect(fileMatchKey('\u304C.mp3'), fileMatchKey('\u304B\u3099.mp3'));
    expect(fileMatchKey('\u30D1'), fileMatchKey('\u30CF\u309A'));
    expect(fileMatchKey('C\u00E1f\u00E9'), fileMatchKey('Ca\u0301fe\u0301'));
  });
}
