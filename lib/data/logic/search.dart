import 'text_fold.dart';

enum SearchKind { song, artist, album, playlist, label, lyric }

/// One thing the search box can find.
class SearchItem {
  const SearchItem({
    required this.kind,
    required this.key,
    required this.text,
    this.otherNames = const [],
    this.count = 0,
  });

  final SearchKind kind;

  /// Identifies the item for the caller (a song id, an artist name, a style
  /// label …).
  final String key;

  /// What the search matches and the screen shows.
  final String text;

  /// What else finds the item, after every match in [text]: a style's genre ([matchesOtherName]).
  final List<String> otherNames;

  /// Used to order equal matches: songs in a label, plays of a song …
  final int count;

  @override
  String toString() => 'SearchItem(${kind.name}, $text, $count)';
}

/// How well an item matched; lower is better.
enum MatchTier { wordStart, insideWord, otherName }

class SearchHit {
  const SearchHit(this.item, this.tier);
  final SearchItem item;
  final MatchTier tier;
}

/// Items with their search text folded once, so typing stays fast.
class SearchIndex {
  SearchIndex(List<SearchItem> items)
      : _entries = [for (final item in items) (item, foldForSearch(item.text))];

  final List<(SearchItem, String)> _entries;

  /// Items whose text contains every word of [query] (accents and case
  /// ignored), or all of it with other spaces and signs: "kpop" is K-pop.
  /// Order: all words at a word start first, then matches inside a word, then
  /// [SearchItem.otherNames], then most [SearchItem.count], then text, then key.
  List<SearchHit> search(String query, {Set<SearchKind>? kinds}) {
    final words = foldForSearch(query)
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return const [];
    final joined = joinedPattern(words.join());
    final hits = <(SearchHit, String)>[];
    for (final (item, folded) in _entries) {
      if (kinds != null && !kinds.contains(item.kind)) continue;
      final tier =
          _matchTier(folded, words) ??
          (joined != null && joined.hasMatch(folded) ? MatchTier.wordStart : null) ??
          (matchesOtherName(item.otherNames, query) ? MatchTier.otherName : null);
      if (tier != null) hits.add((SearchHit(item, tier), folded));
    }
    hits.sort((a, b) {
      final byTier = a.$1.tier.index.compareTo(b.$1.tier.index);
      if (byTier != 0) return byTier;
      final byCount = b.$1.item.count.compareTo(a.$1.item.count);
      if (byCount != 0) return byCount;
      final byText = a.$2.compareTo(b.$2);
      return byText != 0 ? byText : a.$1.item.key.compareTo(b.$1.item.key);
    });
    return [for (final (hit, _) in hits) hit];
  }
}

/// Fewer letters would list every style of a genre before the user has typed a word.
const int _otherNameMinLetters = 3;

/// Whether one of [names] has every word of [query] at a word start, or all of it with other spaces
/// and signs: "stage screen" and "children's" find a genre by either of its names.
bool matchesOtherName(List<String> names, String query) {
  if (names.isEmpty) return false;
  final typed = foldForSearch(query).trim();
  if (_letterOrDigit.allMatches(typed).length < _otherNameMinLetters) return false;
  final words = typed.split(RegExp(r'\s+'));
  final joined = joinedPattern(typed);
  return names.any((name) {
    final folded = foldForSearch(name);
    return _matchTier(folded, words) == MatchTier.wordStart || (joined?.hasMatch(folded) ?? false);
  });
}

final RegExp _letterOrDigit = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// Fewer letters would match by chance: "one" may be the end of "on" and the start of "ear".
const int _joinedMinLetters = 4;

/// Finds the letters and digits of [folded] from the start of a word on, whatever spaces and signs
/// are between them. Null for a short text.
RegExp? joinedPattern(String folded) {
  final letters = [for (final match in _letterOrDigit.allMatches(folded)) match[0]!];
  if (letters.length < _joinedMinLetters) return null;
  return RegExp(
    r'(?<![\p{L}\p{N}])' + letters.join(r'[^\p{L}\p{N}]*'),
    unicode: true,
  );
}

/// The worst tier over all words, or null if a word is missing.
MatchTier? _matchTier(String folded, List<String> words) {
  var tier = MatchTier.wordStart;
  for (final word in words) {
    final wordTier = _bestTierOf(folded, word);
    if (wordTier == null) return null;
    if (wordTier.index > tier.index) tier = wordTier;
  }
  return tier;
}

MatchTier? _bestTierOf(String folded, String word) {
  var at = folded.indexOf(word);
  if (at < 0) return null;
  while (at >= 0) {
    if (_isWordStart(folded, at)) return MatchTier.wordStart;
    at = folded.indexOf(word, at + 1);
  }
  return MatchTier.insideWord;
}

bool _isWordStart(String text, int index) =>
    index == 0 || !_letterOrDigit.hasMatch(text[index - 1]);
