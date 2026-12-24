import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/features/search/search_block_words.dart';
import 'package:music_player/features/search/search_blocks.dart';

const _jpop = SearchBlockKey(SearchBlockKind.style, 'Pop---J-pop');
const _kpop = SearchBlockKey(SearchBlockKind.style, 'Pop---K-pop');
const _japanese = SearchBlockKey(SearchBlockKind.language, 'ja');
const _piano = SearchBlockKey(SearchBlockKind.instrument, 'piano');

/// The words the design's `build` gives, with plain English joins.
String _words(List<SearchBlock> blocks) => joinSearchBlockWords(
  [for (final b in blocks) b.key.value.split('---').last],
  [for (final b in blocks) b.join],
  or: (left, right) => '$left or $right',
  and: (left, right) => '$left and $right',
  group: (words) => '($words)',
  eitherThenAll: (either, rest) => '$either, and $rest',
);

List<SearchBlock> _add(List<SearchBlockKey> keys) =>
    keys.fold(const <SearchBlock>[], addSearchBlock);

void main() {
  test('a block of the same kind as the one before joins with "or", any other with "and"', () {
    final blocks = _add([_jpop, _kpop, _japanese, _japanese]);
    expect([for (final b in blocks) b.join], [SearchJoin.and, SearchJoin.or, SearchJoin.and]);
    expect(flipSearchJoin(blocks, 2).last.join, SearchJoin.or);
    expect(removeSearchBlock(blocks, _kpop).map((b) => b.key), [_jpop, _japanese]);
  });

  test('blocks are evaluated strictly left to right', () {
    final ids = {
      _jpop: {1, 2},
      _kpop: {3},
      _japanese: {1, 3, 4},
      _piano: {4},
    };
    Set<int> idsOf(SearchBlockKey key) => ids[key]!;
    // ((J-pop or K-pop) and Japanese) and Piano, then … or Piano.
    var blocks = _add([_jpop, _kpop, _japanese]);
    expect(evaluateSearchBlocks(blocks, idsOf), {1, 3});
    blocks = addSearchBlock(blocks, _piano);
    expect(evaluateSearchBlocks(blocks, idsOf), isEmpty);
    blocks = flipSearchJoin(blocks, 3);
    expect(evaluateSearchBlocks(blocks, idsOf), {1, 3, 4});
    expect(evaluateSearchBlocks(const [], idsOf), isNull);
  });

  test('the words bracket only where plain reading would group differently', () {
    expect(_words(_add([_jpop, _kpop, _japanese])), 'J-pop or K-pop, and ja');
    expect(_words(_add([_jpop, _japanese])), 'J-pop and ja');
    final orAfter = flipSearchJoin(_add([_jpop, _kpop, _japanese, _piano]), 3);
    expect(_words(orAfter), '(J-pop or K-pop) and ja or piano');
    expect(_words(_add([_japanese, _jpop, _kpop])), 'ja and J-pop or K-pop');
  });

  test('"Add to search:" offers labels with a word starting with the text, biggest first', () {
    const offers = [
      SearchLabelOffer(_kpop, 40),
      SearchLabelOffer(_jpop, 121),
      SearchLabelOffer(SearchBlockKey(SearchBlockKind.style, 'Rock---Pop Rock'), 9),
      SearchLabelOffer(SearchBlockKey(SearchBlockKind.style, 'Folk---Pop Folk'), 3),
      SearchLabelOffer(SearchBlockKey(SearchBlockKind.style, 'Rock---Indie Rock'), 50),
    ];
    String name(SearchBlockKey key) => key.value.split('---').last;
    final found = searchLabelSuggestions(
      offers: offers,
      blocks: const [],
      query: 'pop',
      nameOf: name,
    );
    expect(
      found.map((o) => name(o.key)),
      ['Pop Rock', 'Pop Folk', 'J-pop', 'K-pop'],
      reason: 'names starting with it first; "Indie Rock" has no word starting with it',
    );
    expect(
      searchLabelSuggestions(offers: offers, blocks: _add([_jpop]), query: 'j', nameOf: name),
      isEmpty,
      reason: 'J-pop is already a block',
    );
    for (final (query, expected) in [('kpop', 'K-pop'), ('poprock', 'Pop Rock')]) {
      expect(
        searchLabelSuggestions(
          offers: offers,
          blocks: const [],
          query: query,
          nameOf: name,
        ).map((o) => name(o.key)),
        [expected],
      );
      expect(
        searchPickerList(
          offers: offers,
          kind: SearchBlockKind.style,
          picked: const {},
          query: query,
          nameOf: name,
        ).shown.map((o) => name(o.key)),
        [expected],
      );
    }
  });

  test('a genre finds its styles by the shown name and by the old one, after matches by name', () {
    final l10n = AppLocalizationsEn();
    const score = SearchBlockKey(SearchBlockKind.style, 'Stage & Screen---Score');
    const theme = SearchBlockKey(SearchBlockKind.style, 'Stage & Screen---Theme');
    const filmPop = SearchBlockKey(SearchBlockKind.style, 'Pop---Film Pop');
    const offers = [
      SearchLabelOffer(score, 40),
      SearchLabelOffer(theme, 9),
      SearchLabelOffer(filmPop, 1),
      SearchLabelOffer(_japanese, 50),
    ];
    for (final (query, expected) in [
      ('film', [filmPop, score, theme]),
      ('film, games and stage', [score, theme]),
      ('Stage & Screen', [score, theme]),
    ]) {
      final suggested = searchLabelSuggestions(
        offers: offers,
        blocks: const [],
        query: query,
        nameOf: l10n.searchBlockName,
        otherNamesOf: l10n.searchBlockOtherNames,
      );
      final listed = searchPickerList(
        offers: offers,
        kind: SearchBlockKind.style,
        picked: const {},
        query: query,
        nameOf: l10n.searchBlockName,
        otherNamesOf: l10n.searchBlockOtherNames,
      );
      expect(suggested.map((o) => o.key), expected, reason: query);
      expect(listed.shown.map((o) => o.key), expected, reason: query);
    }
  });

  test('moods read right after any other block', () {
    const sad = SearchBlockKey(SearchBlockKind.mood, 'sad');
    const party = SearchBlockKey(SearchBlockKind.mood, 'party');
    String sentence(List<SearchBlockKey> keys) =>
        AppLocalizationsEn().searchBlocksSentence(_add(keys), '');
    expect(sentence([sad]), 'Songs that are sad');
    expect(sentence([_jpop, party]), 'Songs that are J-pop and good for a party');
    expect(sentence([_piano, sad]), 'Songs with piano and a sad feel');
    expect(sentence([_piano, sad, party]), contains('a sad feel or a party feel'));
    expect(sentence([_piano, _jpop, sad]), 'Songs with piano and J-pop and with a sad feel');
  });

  test('"Playing from" says what the search was, as the design words it', () {
    final l10n = AppLocalizationsEn();
    final blocks = _add([_jpop, _kpop]);
    expect(l10n.searchPlayingFrom('  ', const []), 'Search');
    expect(l10n.searchPlayingFrom('blue ', const []), 'Search “blue”');
    expect(l10n.searchPlayingFrom('', blocks), 'Search: J-pop or K-pop');
    expect(l10n.searchPlayingFrom('blue', blocks), 'Search “blue” · J-pop or K-pop');
  });
}
