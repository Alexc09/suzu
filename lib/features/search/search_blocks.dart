import 'package:flutter/foundation.dart';

import '../../data/database/enums.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/search.dart';
import '../../data/logic/search_fold.dart';
import '../../data/logic/song_facts.dart';

/// Search "building blocks" (design tonal-search-query.js): labels added to a search, joined by
/// "and" / "or" and evaluated strictly left to right: ((b1 op1 b2) op2 b3)… Song sets follow the
/// user's fixes (they come from [LibraryFacts]). Blocks live in memory only: they are not saved
/// across app restarts.

/// What a block is about, in the order of the filter buttons under the search box.
enum SearchBlockKind { voice, style, language, mood, instrument }

/// One label a block stands for: a full style label ("Pop---K-pop"), a language code ("ja"),
/// [vocalsYes] / [vocalsNo], a [SongMood] name or an [InstrumentTag] name. A style is the same key
/// under either of its groups (`isSameStyle`).
@immutable
class SearchBlockKey {
  const SearchBlockKey(this.kind, this.value);

  final SearchBlockKind kind;
  final String value;

  static const String vocalsYes = 'yes';
  static const String vocalsNo = 'no';
  static const SearchBlockKey vocals = SearchBlockKey(SearchBlockKind.voice, vocalsYes);
  static const SearchBlockKey instrumental = SearchBlockKey(SearchBlockKind.voice, vocalsNo);

  /// The Styles-tab label kind behind this block; null for voice blocks (no label page).
  LabelKind? get labelKind => switch (kind) {
    SearchBlockKind.style => LabelKind.style,
    SearchBlockKind.language => LabelKind.language,
    SearchBlockKind.mood => LabelKind.mood,
    SearchBlockKind.instrument => LabelKind.instrument,
    SearchBlockKind.voice => null,
  };

  @override
  bool operator ==(Object other) =>
      other is SearchBlockKey && other.kind == kind && other._identity == _identity;

  String get _identity => kind == SearchBlockKind.style ? styleIdentity(value) : value;

  @override
  int get hashCode => Object.hash(kind, _identity);

  @override
  String toString() => 'SearchBlockKey(${kind.name}, $value)';
}

enum SearchJoin { and, or }

/// A block and how it joins the blocks before it ([join] of the first block is unused).
@immutable
class SearchBlock {
  const SearchBlock(this.key, this.join);

  final SearchBlockKey key;
  final SearchJoin join;

  @override
  bool operator ==(Object other) => other is SearchBlock && other.key == key && other.join == join;

  @override
  int get hashCode => Object.hash(key, join);
}

/// [blocks] with [key] added at the end; unchanged when it is already there. A block of the same
/// kind as the one before joins with "or", any other with "and".
List<SearchBlock> addSearchBlock(List<SearchBlock> blocks, SearchBlockKey key) {
  if (blocks.any((b) => b.key == key)) return blocks;
  final previous = blocks.isEmpty ? null : blocks.last;
  final join = previous != null && previous.key.kind == key.kind ? SearchJoin.or : SearchJoin.and;
  return [...blocks, SearchBlock(key, join)];
}

List<SearchBlock> removeSearchBlock(List<SearchBlock> blocks, SearchBlockKey key) => [
  for (final b in blocks)
    if (b.key != key) b,
];

/// Flips the join in front of the block at [index] ("and" ↔ "or").
List<SearchBlock> flipSearchJoin(List<SearchBlock> blocks, int index) => [
  for (var i = 0; i < blocks.length; i++)
    if (i == index)
      SearchBlock(blocks[i].key, blocks[i].join == SearchJoin.and ? SearchJoin.or : SearchJoin.and)
    else
      blocks[i],
];

/// The songs that pass [blocks], left to right; null when there are no blocks.
Set<int>? evaluateSearchBlocks(List<SearchBlock> blocks, Set<int> Function(SearchBlockKey) idsOf) {
  Set<int>? result;
  for (final block in blocks) {
    final ids = idsOf(block.key);
    if (result == null) {
      result = {...ids};
    } else if (block.join == SearchJoin.or) {
      result.addAll(ids);
    } else {
      result.retainAll(ids);
    }
  }
  return result;
}

/// How the blocks' words join (design `build`): brackets only where plain reading would group
/// differently. "J-pop or K-pop, and Japanese" when one or-group comes first; otherwise
/// "(J-pop or K-pop) and Japanese or …". The functions word each join, so it translates.
String joinSearchBlockWords(
  List<String> words,
  List<SearchJoin> joins, {
  required String Function(String left, String right) or,
  required String Function(String left, String right) and,
  required String Function(String words) group,
  required String Function(String either, String rest) eitherThenAll,
}) {
  var text = words.first;
  var isLoose = false;
  var wraps = 0;
  var firstWrap = -1;
  var hasOrAfterWrap = false;
  for (var i = 1; i < words.length; i++) {
    if (joins[i] == SearchJoin.or) {
      text = or(text, words[i]);
      isLoose = true;
      if (wraps > 0) hasOrAfterWrap = true;
    } else {
      if (isLoose) {
        text = group(text);
        wraps++;
        if (firstWrap < 0) firstWrap = i;
      }
      isLoose = false;
      text = and(text, words[i]);
    }
  }
  final isOrFirst =
      firstWrap > 0 && joins.sublist(1, firstWrap).every((join) => join == SearchJoin.or);
  if (wraps == 1 && !hasOrAfterWrap && isOrFirst) {
    return eitherThenAll(
      words.sublist(0, firstWrap).reduce(or),
      words.sublist(firstWrap).reduce(and),
    );
  }
  return text;
}

/// Whether the sentence reads "Songs that are …" (styles, languages, moods, instrumental) rather
/// than "Songs with …" (vocals, an instrument), by the first block.
bool searchSentenceSaysThatAre(SearchBlockKey first) => !_readsWith(first);

/// "with vocals", "with piano".
bool _readsWith(SearchBlockKey key) =>
    key.kind == SearchBlockKind.instrument || key == SearchBlockKey.vocals;

/// How a mood reads in the sentence.
enum SearchMoodForm {
  /// "Songs that are sad".
  plain,

  /// "Songs with piano and a sad feel": the "with" before it covers it.
  feel,

  /// "Songs with piano and J-pop and with a sad feel".
  withFeel,
}

/// Each block's mood form ([SearchMoodForm.plain] for other kinds). A mood after "with …" would
/// read wrong as a plain word ("Songs with piano and sad"), so it becomes "a sad feel".
List<SearchMoodForm> searchMoodForms(List<SearchBlockKey> keys) {
  final forms = <SearchMoodForm>[];
  for (final (i, key) in keys.indexed) {
    if (i == 0 || key.kind != SearchBlockKind.mood) {
      forms.add(SearchMoodForm.plain);
      continue;
    }
    final followsWith = _readsWith(keys[i - 1]) || forms[i - 1] != SearchMoodForm.plain;
    forms.add(
      followsWith
          ? SearchMoodForm.feel
          : _readsWith(keys.first)
          ? SearchMoodForm.withFeel
          : SearchMoodForm.plain,
    );
  }
  return forms;
}

/// A label the user can add, with its song count.
@immutable
class SearchLabelOffer {
  const SearchLabelOffer(this.key, this.songCount);
  final SearchBlockKey key;
  final int songCount;

  @override
  bool operator ==(Object other) =>
      other is SearchLabelOffer && other.key == key && other.songCount == songCount;

  @override
  int get hashCode => Object.hash(key, songCount);
}

/// Each label's songs after the user's fixes and the counting rules (a style counts when it is
/// in a song's top guesses with a high enough score), built from [LibraryFacts].
class SearchLabelSets {
  SearchLabelSets._(this._idsByKey, this.offers);

  static final SearchLabelSets empty = SearchLabelSets._(const {}, const []);

  factory SearchLabelSets.fromFacts(LibraryFacts facts) {
    final labels = facts.labels;
    final ids = <SearchBlockKey, Set<int>>{};
    final offers = <SearchLabelOffer>[];

    for (final MapEntry(key: songId, value: styles) in labels.stylesBySongId.entries) {
      for (final style in styles) {
        (ids[SearchBlockKey(SearchBlockKind.style, style)] ??= {}).add(songId);
      }
    }
    void addCounts(SearchBlockKind kind, Iterable<(String, int)> all, Set<String> shown) {
      for (final (label, count) in all) {
        if (shown.contains(label)) offers.add(SearchLabelOffer(SearchBlockKey(kind, label), count));
      }
    }

    addCounts(
      SearchBlockKind.style,
      [for (final c in labels.allStyleCounts) (c.label, c.songCount)],
      {for (final c in labels.styleCounts) c.label},
    );

    for (final MapEntry(key: songId, value: code) in labels.languageBySongId.entries) {
      (ids[SearchBlockKey(SearchBlockKind.language, code)] ??= {}).add(songId);
    }
    addCounts(
      SearchBlockKind.language,
      [for (final c in labels.allLanguageCounts) (c.label, c.songCount)],
      {for (final c in labels.languageCounts) c.label},
    );

    final vocals = <int>{};
    final instrumental = <int>{};
    for (final fact in facts.factsBySongId.values) {
      (fact.hasVocals ? vocals : instrumental).add(fact.songId);
    }
    ids[SearchBlockKey.vocals] = vocals;
    ids[SearchBlockKey.instrumental] = instrumental;
    offers
      ..add(SearchLabelOffer(SearchBlockKey.vocals, vocals.length))
      ..add(SearchLabelOffer(SearchBlockKey.instrumental, instrumental.length));

    final families = labels.families;
    for (final MapEntry(key: songId, value: tags) in families.moodsBySongId.entries) {
      for (final tag in tags) {
        (ids[SearchBlockKey(SearchBlockKind.mood, tag.name)] ??= {}).add(songId);
      }
    }
    addCounts(
      SearchBlockKind.mood,
      [
        for (final mood in SongMood.values)
          for (final c in families.allMoodCounts)
            if (c.label == mood.name) (c.label, c.songCount),
      ],
      {for (final c in families.moodCounts) c.label},
    );
    for (final MapEntry(key: songId, value: tags) in families.instrumentsBySongId.entries) {
      for (final tag in tags) {
        (ids[SearchBlockKey(SearchBlockKind.instrument, tag.name)] ??= {}).add(songId);
      }
    }
    addCounts(
      SearchBlockKind.instrument,
      [for (final c in families.allInstrumentCounts) (c.label, c.songCount)],
      {for (final c in families.instrumentCounts) c.label},
    );

    return SearchLabelSets._(ids, offers);
  }

  final Map<SearchBlockKey, Set<int>> _idsByKey;

  /// Every label that can be added, biggest first inside each kind (moods in their own order);
  /// hidden labels left out.
  final List<SearchLabelOffer> offers;

  Set<int> idsOf(SearchBlockKey key) => _idsByKey[key] ?? const {};
}

/// "Add to search:" while typing (design `suggestHTML`): up to [limit] labels with a word that
/// starts with [query] (accents and case ignored, and from 4 letters on spaces and signs: "kpop"),
/// names starting with it first, labels found only by one of their [otherNamesOf] last, then the
/// biggest, then by name. Labels already in [blocks] are left out.
List<SearchLabelOffer> searchLabelSuggestions({
  required List<SearchLabelOffer> offers,
  required List<SearchBlock> blocks,
  required String query,
  required String Function(SearchBlockKey key) nameOf,
  List<String> Function(SearchBlockKey key)? otherNamesOf,
  int limit = 4,
}) {
  final typed = foldForMatching(query).text;
  if (typed.isEmpty) return const [];
  final inBlocks = {for (final b in blocks) b.key};
  final joined = joinedPattern(typed);
  final matches = <(SearchLabelOffer, String, int)>[];
  for (final offer in offers) {
    if (inBlocks.contains(offer.key)) continue;
    final name = nameOf(offer.key);
    final folded = foldForMatching(name).text;
    final startsWith = folded.startsWith(typed);
    if (startsWith || folded.contains(' $typed') || (joined != null && joined.hasMatch(folded))) {
      matches.add((offer, name, startsWith ? 0 : 1));
    } else if (matchesOtherName(otherNamesOf?.call(offer.key) ?? const [], query)) {
      matches.add((offer, name, 2));
    }
  }
  matches.sort((a, b) {
    if (a.$3 != b.$3) return a.$3.compareTo(b.$3);
    final byCount = b.$1.songCount.compareTo(a.$1.songCount);
    return byCount != 0 ? byCount : a.$2.toLowerCase().compareTo(b.$2.toLowerCase());
  });
  return [for (final m in matches.take(limit)) m.$1];
}

/// A filter button's list shows this many styles until something is typed, then
/// [searchPickerStyleCapTyping].
const int searchPickerStyleCap = 16;
const int searchPickerStyleCapTyping = 40;

/// The list one filter button opens: with [query], the labels whose name matches
/// (word starts first, those found only by one of their [otherNamesOf] last, then the biggest);
/// styles show the picked ones plus the [styleCap] biggest (40 while typing). [total] counts every match; [hasMore] says some are left out.
({List<SearchLabelOffer> shown, int total, bool hasMore}) searchPickerList({
  required List<SearchLabelOffer> offers,
  required SearchBlockKind kind,
  required Set<SearchBlockKey> picked,
  required String query,
  required String Function(SearchBlockKey key) nameOf,
  List<String> Function(SearchBlockKey key)? otherNamesOf,
  int styleCap = searchPickerStyleCap,
  int styleCapTyping = searchPickerStyleCapTyping,
}) {
  final typed = foldForMatching(query).text;
  final joined = joinedPattern(typed);
  int rank(SearchLabelOffer offer) {
    final name = foldForMatching(nameOf(offer.key)).text;
    if (name.startsWith(typed)) return 0;
    if (name.contains(' $typed')) return 1;
    if (name.contains(typed)) return 2;
    if (joined != null && joined.hasMatch(name)) return 1;
    return matchesOtherName(otherNamesOf?.call(offer.key) ?? const [], query) ? 3 : -1;
  }

  var list = [
    for (final offer in offers)
      if (offer.key.kind == kind && (typed.isEmpty || rank(offer) >= 0)) offer,
  ];
  if (typed.isNotEmpty) {
    list.sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : b.songCount.compareTo(a.songCount);
    });
  }
  final total = list.length;
  if (kind != SearchBlockKind.style) return (shown: list, total: total, hasMore: false);
  final cap = typed.isEmpty ? styleCap : styleCapTyping;
  final rest = [
    for (final o in list)
      if (!picked.contains(o.key)) o,
  ];
  list = [
    for (final o in list)
      if (picked.contains(o.key)) o,
    ...rest.take(cap),
  ];
  return (shown: list, total: total, hasMore: rest.length > cap);
}
