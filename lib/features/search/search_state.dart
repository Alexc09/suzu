import 'package:flutter/foundation.dart';

import '../../data/logic/fuzzy_search.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/search.dart';
import 'search_blocks.dart';
import 'search_engine.dart';

/// "Browse by" (an AI part): the biggest labels, and how many songs the counts cover.
@immutable
class BrowseBy {
  const BrowseBy({
    required this.styles,
    required this.languages,
    required this.analysedSongCount,
    required this.songCount,
    this.isAnalysisActive = false,
  });

  final List<LabelCount> styles;
  final List<LabelCount> languages;
  final int analysedSongCount;
  final int songCount;

  /// The phone is analysing songs now (or waits for charging to go on).
  final bool isAnalysisActive;

  /// Some songs have no AI tags yet: still being analysed, or they couldn't be analysed.
  bool get isAnalysing => analysedSongCount < songCount;
  bool get isEmpty => styles.isEmpty && languages.isEmpty;
}

/// Where the Lyrics group is: it is searched a moment after typing stops (spec §4.9).
enum LyricsSearch {
  /// Nothing typed.
  idle,

  /// "Searching lyrics…".
  searching,

  /// The lines found (maybe none: "No lyrics on this phone match").
  done,
}

@immutable
class SearchState {
  const SearchState({
    this.isLoading = true,
    this.loadError,
    this.query = '',
    this.blocks = const [],
    this.labelSets,
    this.recent = const [],
    this.groups = const {},
    this.isAnswered = false,
    this.lyricsSearch = LyricsSearch.idle,
    this.lyricHits = const [],
    this.fixedQuery,
    this.expandedGroups = const {},
    this.songsById = const {},
    this.browseBy,
    this.isAiEnabled = true,
  });

  final bool isLoading;
  final Object? loadError;
  final String query;

  /// The building blocks on, left to right (kept while AI is off, but not applied).
  final List<SearchBlock> blocks;

  /// Each label's songs, for the blocks, the picker and the suggestions; null with AI off or
  /// before the first load.
  final SearchLabelSets? labelSets;
  final List<String> recent;

  /// Results by group, in the page's order, lyrics apart. Empty with no query and no filters.
  final Map<SearchKind, List<FuzzyHit>> groups;

  /// [groups] are for the text and blocks shown now. False while the answer for a new text (or for
  /// a changed library, when songs left the results) is on its way.
  final bool isAnswered;
  final LyricsSearch lyricsSearch;

  /// The Lyrics group's lines, once [lyricsSearch] is done.
  final List<FuzzyHit> lyricHits;

  /// For "Showing results for …": the typed words as the best result read them, when that
  /// needed a typo fix.
  final String? fixedQuery;
  final Set<SearchKind> expandedGroups;
  final Map<int, SearchSong> songsById;
  final BrowseBy? browseBy;
  final bool isAiEnabled;

  bool get hasQuery => query.trim().isNotEmpty;
  bool get hasBlocks => isAiEnabled && blocks.isNotEmpty;

  /// Typing or a block is on: the page shows results (or "No results") instead of recent
  /// searches and Browse by.
  bool get showsResults => hasQuery || hasBlocks;

  /// Songs that pass the blocks and the typed text (the sentence's count).
  int get songCount => groups[SearchKind.song]?.length ?? 0;
  bool get hasNoResults =>
      showsResults && !isLoading && isAnswered && groups.isEmpty && lyricHits.isEmpty;

  /// The library has no songs. Only once it is loaded.
  bool get hasNoMusic => !isLoading && songsById.isEmpty;

  /// The Lyrics group shows (searching, lines, or none) whenever text is typed.
  bool get showsLyrics => hasQuery && !isLoading && loadError == null && !hasNoMusic;

  SearchState copyWith({
    bool? isLoading,
    Object? Function()? loadError,
    String? query,
    List<SearchBlock>? blocks,
    SearchLabelSets? Function()? labelSets,
    List<String>? recent,
    Map<SearchKind, List<FuzzyHit>>? groups,
    bool? isAnswered,
    LyricsSearch? lyricsSearch,
    List<FuzzyHit>? lyricHits,
    String? Function()? fixedQuery,
    Set<SearchKind>? expandedGroups,
    Map<int, SearchSong>? songsById,
    BrowseBy? Function()? browseBy,
    bool? isAiEnabled,
  }) => SearchState(
    isLoading: isLoading ?? this.isLoading,
    loadError: loadError == null ? this.loadError : loadError(),
    query: query ?? this.query,
    blocks: blocks ?? this.blocks,
    labelSets: labelSets == null ? this.labelSets : labelSets(),
    recent: recent ?? this.recent,
    groups: groups ?? this.groups,
    isAnswered: isAnswered ?? this.isAnswered,
    lyricsSearch: lyricsSearch ?? this.lyricsSearch,
    lyricHits: lyricHits ?? this.lyricHits,
    fixedQuery: fixedQuery == null ? this.fixedQuery : fixedQuery(),
    expandedGroups: expandedGroups ?? this.expandedGroups,
    songsById: songsById ?? this.songsById,
    browseBy: browseBy == null ? this.browseBy : browseBy(),
    isAiEnabled: isAiEnabled ?? this.isAiEnabled,
  );
}
