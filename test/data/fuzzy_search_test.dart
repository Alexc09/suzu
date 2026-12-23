import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/fuzzy_search.dart';
import 'package:music_player/data/logic/romaji_kana.dart';
import 'package:music_player/data/logic/search.dart';
import 'package:music_player/data/logic/search_fold.dart';
import 'package:music_player/data/logic/typo_distance.dart';

/// A made-up song: title, artist, album, folder.
SearchDoc song(
  String key,
  String title, {
  String artist = '',
  String album = '',
  String folder = '',
}) => SearchDoc(
  kind: SearchKind.song,
  key: key,
  fields: [
    SearchField(title, SearchFieldRole.main),
    SearchField(artist, SearchFieldRole.other),
    SearchField(album, SearchFieldRole.other),
    SearchField(folder, SearchFieldRole.folder),
  ],
);

FuzzySearchIndex indexOf(List<SearchDoc> docs) =>
    FuzzySearchIndex(docs, const SearchTuning());

List<String> keys(List<FuzzyHit> hits) => [for (final h in hits) h.doc.key];

/// The original text each match of [hit] highlights.
List<String> highlighted(FuzzyHit hit) => [
  for (final m in hit.matches)
    () {
      final text = hit.doc.fields[m.field].text;
      final (start, end) = foldForMatching(
        text,
        withOffsets: true,
      ).originalRange(m.start, m.end);
      return text.substring(start, end);
    }(),
];

void main() {
  test('a word that is nowhere as typed matches with other spaces and signs', () {
    final index = indexOf([
      for (final title in ['Hip Hop Nights', 'K-pop Days', 'J-pop Days', 'On Central Street'])
        song(title, title),
    ]);
    expect(keys(index.search('hiphop')), ['Hip Hop Nights']);
    expect(highlighted(index.search('hiphop').single), ['Hip Hop']);
    expect(index.search('hiphop').single.usedTypo, isFalse);
    expect(keys(index.search('kpop')).first, 'K-pop Days');
    expect(keys(index.search('kpop days')).first, 'K-pop Days');
    expect(keys(index.search('nights hiphop')), ['Hip Hop Nights']);

    // Not when the word is there as typed: "on ce…" would come between.
    final withOnce = indexOf([song('1', 'Only Once'), song('2', 'On Central Street')]);
    expect(keys(withOnce.search('once')), ['1']);
  });

  group('folding', () {
    test('case, accents and punctuation', () {
      expect(foldForMatching('Éclair, de LUNE!').text, 'eclair de lune');
      expect(foldForMatching('Café au lait').text, 'cafe au lait');
      expect(foldForMatching("Don't stop").text, 'dont stop');
      expect(foldForMatching('  ...  ').text, '');
    });

    test('width: full-width Latin and half-width katakana', () {
      expect(foldForMatching('ＮＩＧＨＴ　ＢＵＳ１２').text, 'night bus12');
      expect(foldForMatching('ｶﾞﾗｽ').text, foldForMatching('ガラス').text);
    });

    test('katakana and hiragana fold together; ー is dropped', () {
      expect(foldForMatching('ホタル').text, 'ほたる');
      expect(foldForMatching('ラーメン').text, 'らめん');
      expect(foldForMatching('ガ').text, 'が');
    });

    test('Hangul jamo compose; choseong reads the initials', () {
      expect(foldForMatching('사랑').text, '사랑');
      expect(choseongOf('사랑 노래'), 'ㅅㄹ ㄴㄹ');
      expect(choseongOf('night'), isNull);
      expect(isChoseongWord('ㅅㄹ'), isTrue);
      expect(isChoseongWord('사ㄹ'), isFalse);
    });

    test('offsets map folded ranges back to the original text', () {
      final folded = foldForMatching('Ｓtraße · ｶﾞﾗｽ', withOffsets: true);
      expect(folded.text, 'strasse がらす');
      expect(folded.originalRange(0, 1), (0, 1));
      expect(folded.originalRange(4, 6), (4, 5), reason: 'ß became "ss"');
      expect(folded.originalRange(8, 9), (9, 11), reason: 'ｶﾞ is two units');
    });
  });

  group('romaji', () {
    test('Hepburn and common spellings', () {
      expect(romajiToHiragana('hotaru'), 'ほたる');
      expect(romajiToHiragana('shinkansen'), 'しんかんせん');
      expect(romajiToHiragana('sinkansen'), 'しんかんせん');
      expect(romajiToHiragana('tsukimi'), 'つきみ');
      expect(romajiToHiragana('tukimi'), 'つきみ');
      expect(romajiToHiragana('kitte'), 'きって');
      expect(romajiToHiragana('matcha'), 'まっちゃ');
      expect(romajiToHiragana('konnichiha'), 'こんにちは');
      expect(romajiToHiragana('kyou'), 'きょう');
      expect(romajiToHiragana('jyuu'), 'じゅう');
    });

    test('a word still being typed keeps the finished syllables', () {
      expect(romajiToHiragana('hotar'), 'ほた');
      expect(romajiToHiragana('sh'), isNull);
    });

    test('words that are not romaji give null', () {
      expect(romajiToHiragana('test'), isNull);
      expect(romajiToHiragana('night'), isNull);
      expect(romajiToHiragana('abc1'), isNull);
    });
  });

  group('typos', () {
    test('one wrong, missing, extra or swapped letter', () {
      expect(isWithinTypos('lantren', 'lantern', 1), isTrue); // swapped
      expect(isWithinTypos('lanturn', 'lantern', 1), isTrue); // wrong
      expect(isWithinTypos('lantrn', 'lantern', 1), isTrue); // missing
      expect(isWithinTypos('lanteern', 'lantern', 1), isTrue); // extra
      expect(isWithinTypos('lnatren', 'lantern', 1), isFalse);
      expect(isWithinTypos('lnatren', 'lantern', 2), isTrue);
      expect(isWithinTypos('lantren', 'lantern', 0), isFalse);
    });
  });

  group('ranking', () {
    final index = indexOf([
      song('inside', 'Moonlantern', artist: 'Glass Bus'),
      song('start', 'Paper Lanterns', artist: 'Glass Bus'),
      song('field', 'Lanterns at Dusk', artist: 'Quiet Pier'),
      song('artist', 'Harbour Song', artist: 'Lantern Club'),
      song('typo', 'Lantren Walk', artist: 'Quiet Pier'),
    ]);

    test('word starts by score, then inside a word, then typos', () {
      expect(keys(index.search('lantern')), [
        'field', // the title starts with it: 4 + title bonus 0.5
        'artist', // the artist starts with it: 4
        'start', // a title word starts with it: 3 + 0.5
        'inside', // inside a word
        'typo', // one typo away
      ]);
    });

    test('scores follow the spec', () {
      final hits = {for (final h in index.search('lantern')) h.doc.key: h};
      expect(hits['field']!.score, 4.5);
      expect(hits['start']!.score, 3.5);
      expect(hits['artist']!.score, 4);
      expect(hits['inside']!.score, 2.5);
      expect(hits['typo']!.score, 1.5);
      expect(hits['typo']!.step, MatchStep.typo);
      expect(hits['typo']!.fixes, ['lantren']);
    });

    test('every word must match, in any field', () {
      expect(keys(index.search('paper glass')), ['start']);
      expect(index.search('paper pier'), isEmpty);
      expect(highlighted(index.search('paper glass').single), [
        'Paper',
        'Glass',
      ]);
    });

    test('typos only for words of 4+ letters; exact matches win', () {
      final short = indexOf([song('1', 'Bat'), song('2', 'Cat')]);
      expect(keys(short.search('bat')), ['1']);
      expect(keys(short.search('cta')), isEmpty);
      final typo = indexOf([song('1', 'Glass River'), song('2', 'Silver')]);
      final hit = typo.search('rivr').single;
      expect(hit.doc.key, '1');
      expect(hit.fixes, ['river']);
      expect(highlighted(hit), ['River']);
    });

    test('a typo at the start of a longer word scores 0.8', () {
      final typo = indexOf([song('1', 'Wanderers')]);
      final hit = typo.search('wnader').single;
      expect(hit.score, 0.8 + 0.5);
      expect(hit.fixes, ['wanderers']);
      expect(highlighted(hit), ['Wander']);
    });

    test('typo forgiveness follows the tuning', () {
      final off = FuzzySearchIndex([
        song('1', 'Glass River'),
      ], const SearchTuning(typoMaxEdits: 0));
      expect(off.search('rivr'), isEmpty);
    });

    test('folder matches count, at a lower weight', () {
      final folders = indexOf([
        song('folder', 'Untitled 1', folder: 'Rainy Days'),
        song('title', 'Rainy Window'),
      ]);
      final hits = folders.search('rainy');
      expect(keys(hits), ['title', 'folder']);
      expect(hits.last.score, 2, reason: '4 × folder weight 0.5');
    });

    test('artists, albums and labels order by count within a step', () {
      final named = indexOf([
        const SearchDoc(
          kind: SearchKind.artist,
          key: 'small',
          count: 2,
          fields: [SearchField('Lantern Club', SearchFieldRole.main)],
        ),
        const SearchDoc(
          kind: SearchKind.artist,
          key: 'big',
          count: 9,
          fields: [SearchField('The Lantern Kids', SearchFieldRole.main)],
        ),
      ]);
      expect(keys(named.search('lantern')), ['big', 'small']);
    });
  });

  group('languages', () {
    final index = indexOf([
      song('kata', 'ホタル並木', artist: 'タヌキ'),
      song('hira', 'ほたるの歌'),
      song('half', 'ﾎﾀﾙ ﾃﾞｲｽﾞ'),
      song('kanji', '蛍の歌'),
      song('ko', '사랑 노래', artist: '하늘'),
      song('ko2', '사과 나무'),
    ]);

    test('kana fold across scripts and widths', () {
      expect(keys(index.search('ほたる')).toSet(), {'kata', 'hira', 'half'});
      expect(keys(index.search('ホタル')).toSet(), {'kata', 'hira', 'half'});
    });

    test('romaji finds kana, not kanji', () {
      final hits = index.search('hotaru');
      expect(keys(hits).toSet(), {'kata', 'hira', 'half'});
      expect(highlighted(hits.firstWhere((h) => h.doc.key == 'kata')), ['ホタル']);
      expect(keys(index.search('hotar')).toSet(), {'kata', 'hira', 'half'});
      expect(keys(index.search('tanuki')), ['kata']);
    });

    test('Korean initial consonants find syllables', () {
      expect(keys(index.search('ㅅㄹ')), ['ko']);
      expect(keys(index.search('ㅅ')).toSet(), {'ko', 'ko2'});
      expect(highlighted(index.search('ㅅㄹ').single), ['사랑']);
    });

    test('a Korean last syllable still being typed matches', () {
      expect(keys(index.search('사라')), ['ko'], reason: '라 → 랑');
      expect(keys(index.search('살')), ['ko'], reason: '살 → 사랑');
      expect(highlighted(index.search('살').single), ['사랑']);
      expect(keys(index.search('사')).toSet(), {'ko', 'ko2'});
    });
  });
}
