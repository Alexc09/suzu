import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/fuzzy_search.dart';
import 'package:music_player/data/logic/search.dart';
import 'package:music_player/data/logic/search_fold.dart';
import 'package:music_player/data/logic/song_filter.dart';
import 'package:music_player/data/logic/song_sort.dart';
import 'package:music_player/data/logic/text_fold.dart';
import 'package:music_player/data/saved_tags/file_match_key.dart';
import 'package:music_player/data/saved_tags/saved_tags_matcher.dart';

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
      '\u304B\u3099', // Japanese か with a voicing mark
      '\u1112\u1161\u11AB', // Korean 한 in its parts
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

  test('files that differ in a Vietnamese accent are never taken for each other', () {
    expect(fileMatchKey('Bạn.mp3'), isNot(fileMatchKey('Bán.mp3')));
    expect(fileMatchKey('Mưa.mp3'), isNot(fileMatchKey('Mua.mp3')));
    final match = matchSavedTags(
      const [TaggedLocation(relativePath: '', fileName: 'Bán.mp3')],
      const [SongLocation(songId: 1, relativePath: 'Music/', fileName: 'Bạn.mp3')],
    );
    expect(match.entryIndexBySongId, isEmpty);
  });
}
