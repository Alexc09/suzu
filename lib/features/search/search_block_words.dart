import '../../core/l10n/app_localizations.dart';
import '../../data/database/enums.dart';
import '../../data/logic/labels.dart';
import 'search_blocks.dart';

/// Words for building blocks (design tonal-search-query.js), so every place names a block the
/// same way.
extension SearchBlockWords on AppLocalizations {
  /// "J-pop", "Japanese", "Vocals", "Party", "Piano".
  String searchBlockName(SearchBlockKey key) => switch (key.kind) {
    SearchBlockKind.style => labelDisplayName(LabelKind.style, key.value),
    SearchBlockKind.language => labelDisplayName(LabelKind.language, key.value),
    SearchBlockKind.voice =>
      key.value == SearchBlockKey.vocalsYes ? searchVocals : searchInstrumental,
    SearchBlockKind.sound => soundTagName(key.value),
    SearchBlockKind.instrument => instrumentTagName(key.value),
  };

  /// "style", "language", "voice", "sound", "instrument".
  String searchBlockKindWord(SearchBlockKind kind) => searchBlockKind(kind.name);

  /// The block inside the sentence: "J-pop", "sung in Japanese", "with vocals", "with piano".
  String _phrase(SearchBlockKey key) => switch (key.kind) {
    SearchBlockKind.style => searchBlockName(key),
    SearchBlockKind.language => searchPhraseLanguage(searchBlockName(key)),
    SearchBlockKind.voice =>
      key.value == SearchBlockKey.vocalsYes ? searchPhraseVocals : searchPhraseInstrumental,
    SearchBlockKind.sound => searchPhraseSound(key.value),
    SearchBlockKind.instrument => searchPhraseInstrument(instrumentTagNameLower(key.value)),
  };

  String _join(List<SearchBlock> blocks, String Function(SearchBlockKey) word) =>
      joinSearchBlockWords(
        [for (final b in blocks) word(b.key)],
        [for (final b in blocks) b.join],
        or: (left, right) => searchWordsOr(left, right),
        and: (left, right) => searchWordsAnd(left, right),
        group: searchWordsGroup,
        eitherThenAll: searchWordsEitherThenAll,
      );

  /// "J-pop or K-pop, and Japanese" (names only), for the no-results title.
  String searchBlocksShort(List<SearchBlock> blocks) => _join(blocks, searchBlockName);

  /// "Playing from" for songs played from Search (design tonal-search.js): "Search", "Search
  /// “blue”", "Search: J-pop or K-pop" or "Search “blue” · J-pop or K-pop". [blocks] are the
  /// blocks that apply (none while AI is off).
  String searchPlayingFrom(String query, List<SearchBlock> blocks) {
    final text = query.trim();
    if (blocks.isEmpty) return text.isEmpty ? navSearch : searchPlayingFromText(text);
    final short = searchBlocksShort(blocks);
    return text.isEmpty
        ? searchPlayingFromBlocks(short)
        : searchPlayingFromTextAndBlocks(text, short);
  }

  /// "Songs that are J-pop or K-pop, and sung in Japanese", plus ", and match “text”" when text
  /// is typed. The count goes beside it ([searchSentenceCount]).
  String searchBlocksSentence(List<SearchBlock> blocks, String typed) {
    final words = _join(blocks, _phrase);
    final sentence = searchSentenceSaysThatAre(blocks.first.key)
        ? searchSentenceThatAre(words)
        : searchSentence(words);
    return typed.isEmpty ? sentence : searchSentenceWithText(sentence, typed);
  }
}
