import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/genre_name.dart';
import '../../core/l10n/language_name.dart';
import '../../core/l10n/word_in_sentence.dart';
import '../../data/database/enums.dart';
import '../../data/logic/labels.dart';
import 'search_blocks.dart';

/// Words for building blocks (design tonal-search-query.js), so every place names a block the
/// same way.
extension SearchBlockWords on AppLocalizations {
  /// "J-pop", "Japanese", "Vocals", "Party", "Piano".
  String searchBlockName(SearchBlockKey key) => switch (key.kind) {
    SearchBlockKind.style => labelDisplayName(LabelKind.style, key.value),
    SearchBlockKind.language => languageName(key.value, this),
    SearchBlockKind.voice =>
      key.value == SearchBlockKey.vocalsYes ? searchVocals : searchInstrumental,
    SearchBlockKind.mood => moodName(key.value),
    SearchBlockKind.instrument => instrumentTagName(key.value),
  };

  /// What finds a block besides its name: a style's genre.
  List<String> searchBlockOtherNames(SearchBlockKey key) => key.kind == SearchBlockKind.style
      ? genreSearchNames(this, styleGroupName(key.value))
      : const [];

  /// "style", "language", "voice", "mood", "instrument".
  String searchBlockKindWord(SearchBlockKind kind) => searchBlockKind(kind.name);

  /// The block inside the sentence: "J-pop", "sung in Japanese", "with vocals", "with piano".
  String _phrase(SearchBlockKey key, SearchMoodForm moodForm) => switch (key.kind) {
    SearchBlockKind.style => searchBlockName(key),
    SearchBlockKind.language => searchPhraseLanguage(languageNameInSentence(key.value, this)),
    SearchBlockKind.voice =>
      key.value == SearchBlockKey.vocalsYes ? searchPhraseVocals : searchPhraseInstrumental,
    SearchBlockKind.mood => switch (moodForm) {
      SearchMoodForm.plain => searchPhraseMood(key.value),
      SearchMoodForm.feel => searchPhraseMoodFeel(key.value),
      SearchMoodForm.withFeel => searchPhraseWithFeel(searchPhraseMoodFeel(key.value)),
    },
    SearchBlockKind.instrument => searchPhraseInstrument(instrumentTagNameLower(key.value)),
  };

  String _join(List<SearchBlock> blocks, List<String> words) => withFittingAndOr(
    this,
    joinSearchBlockWords(
      words,
      [for (final b in blocks) b.join],
      or: (left, right) => searchWordsOr(left, right),
      and: (left, right) => searchWordsAnd(left, right),
      group: searchWordsGroup,
      eitherThenAll: searchWordsEitherThenAll,
    ),
  );

  /// "J-pop or K-pop, and Japanese" (names only), for the no-results title.
  String searchBlocksShort(List<SearchBlock> blocks) =>
      _join(blocks, [for (final b in blocks) searchBlockName(b.key)]);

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
    final forms = searchMoodForms([for (final b in blocks) b.key]);
    final words = _join(blocks, [for (final (i, b) in blocks.indexed) _phrase(b.key, forms[i])]);
    final sentence = searchSentenceSaysThatAre(blocks.first.key)
        ? searchSentenceThatAre(words)
        : searchSentence(words);
    return typed.isEmpty ? sentence : searchSentenceWithText(sentence, typed);
  }
}
