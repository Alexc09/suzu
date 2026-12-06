import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/analysis/analysis_running.dart';
import '../../data/config/tuning.dart';
import '../../data/database/app_database.dart';
import '../../data/logic/fuzzy_search.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/search.dart';
import '../../data/providers.dart';
import '../../core/settings/ai_enabled.dart';
import '../../data/repositories/playlist_repository.dart';
import '../../data/settings/recent_searches_store.dart';
import '../../data/settings/settings_providers.dart';
import 'search_actions.dart';
import 'search_backend.dart';
import 'search_engine.dart';
import 'search_lyrics_source.dart';

/// The language filter chips (spec §4.9: Japanese, Korean). The Vocals, Instrumental, Relaxed
/// and Energetic chips wait for a data-layer query that applies the user's voice and mood
/// fixes (decision §0: every filter uses fixed tags); listed in the milestone-1 report.
const List<String> searchLanguageFilterCodes = ['ja', 'ko'];

/// How many recent searches are kept (spec §6.6).
const int maxRecentSearches = 6;

/// Browse by shows the 8 biggest style groups (spec §4.9).
const int browseStyleChipCount = 8;

/// Browse by shows languages sung on at least this many songs (spec §4.9).
const int browseLanguageMinSongs = 5;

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
    this.languageFilters = const {},
    this.languageFilterCounts = const {},
    this.recent = const [],
    this.groups = const {},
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

  /// Selected language filter chips (Whisper codes).
  final Set<String> languageFilters;

  /// Songs per filter chip language; a chip with 0 is disabled.
  final Map<String, int> languageFilterCounts;
  final List<String> recent;

  /// Results by group, in the page's order, lyrics apart. Empty with no query and no filters.
  final Map<SearchKind, List<FuzzyHit>> groups;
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
  bool get hasFilters => languageFilters.isNotEmpty;

  /// Typing or a filter is on: the page shows results (or "No results") instead of recent
  /// searches and Browse by.
  bool get showsResults => hasQuery || hasFilters;
  bool get hasNoResults => showsResults && !isLoading && groups.isEmpty && lyricHits.isEmpty;

  /// The Lyrics group shows (searching, lines, or none) whenever text is typed.
  bool get showsLyrics => hasQuery && !isLoading && loadError == null;

  SearchState copyWith({
    bool? isLoading,
    Object? loadError,
    String? query,
    Set<String>? languageFilters,
    Map<String, int>? languageFilterCounts,
    List<String>? recent,
    Map<SearchKind, List<FuzzyHit>>? groups,
    LyricsSearch? lyricsSearch,
    List<FuzzyHit>? lyricHits,
    String? Function()? fixedQuery,
    Set<SearchKind>? expandedGroups,
    Map<int, SearchSong>? songsById,
    BrowseBy? Function()? browseBy,
    bool? isAiEnabled,
  }) => SearchState(
    isLoading: isLoading ?? this.isLoading,
    loadError: loadError ?? this.loadError,
    query: query ?? this.query,
    languageFilters: languageFilters ?? this.languageFilters,
    languageFilterCounts: languageFilterCounts ?? this.languageFilterCounts,
    recent: recent ?? this.recent,
    groups: groups ?? this.groups,
    lyricsSearch: lyricsSearch ?? this.lyricsSearch,
    lyricHits: lyricHits ?? this.lyricHits,
    fixedQuery: fixedQuery == null ? this.fixedQuery : fixedQuery(),
    expandedGroups: expandedGroups ?? this.expandedGroups,
    songsById: songsById ?? this.songsById,
    browseBy: browseBy == null ? this.browseBy : browseBy(),
    isAiEnabled: isAiEnabled ?? this.isAiEnabled,
  );
}

/// The Search tab (spec §4.9): one forgiving box over songs, artists, albums, playlists, labels
/// and lyric lines; grouped results; recent searches; and the AI filters and Browse by. The
/// index lives in [searchBackendProvider] (a background isolate); the lyrics come from
/// [searchLyricsSourceProvider].
class SearchViewModel extends Notifier<SearchState> {
  SearchViewModel(this.favouritesName);

  /// "Favourites", as the Playlists group shows it.
  final String favouritesName;

  bool _isIndexReady = false;
  LibraryLabels? _labels;
  List<SearchSong> _songs = const [];
  List<PlaylistSummary> _playlists = const [];
  List<SearchLyricLine> _lyricLines = const [];
  int _favouriteCount = 0;
  int _rebuildGeneration = 0;
  final Set<String> _loaded = {};
  static const _parts = {'songs', 'playlists', 'favourites', 'lyrics'};

  /// The latest answers, before the language filters.
  SearchResults? _main;
  SearchResults? _lyrics;
  Timer? _lyricsTimer;

  SearchBackend get _backend => ref.read(searchBackendProvider);
  SearchTuning get _tuning => ref.read(tuningProvider).search;

  SavedRecentSearches get _recentStore => ref.read(savedRecentSearchesProvider);

  /// Saves run one after another, so a later change never lands before an earlier one.
  Future<void> _lastSave = Future.value();

  /// True once the user changed the recent searches; the saved list then no longer replaces
  /// what the screen shows.
  bool _isRecentChanged = false;

  @override
  SearchState build() {
    final isAiEnabled = ref.watch(aiEnabledProvider);
    _loaded.clear();
    _isIndexReady = false;
    _main = null;
    _lyrics = null;
    _isRecentChanged = false;
    _loadRecent();
    final subscriptions = [
      ref.watch(libraryRepositoryProvider).watchPresentSongs().listen(_onSongs, onError: _onError),
      ref
          .watch(playlistRepositoryProvider)
          .watchPlaylists()
          .listen(_onPlaylists, onError: _onError),
      ref
          .watch(favouritesRepositoryProvider)
          .watchFavouriteSongIds()
          .listen(_onFavourites, onError: _onError),
      ref.watch(searchLyricsSourceProvider).watchLines().listen(_onLyricLines, onError: _onError),
    ];
    // New AI tags were saved: the Browse by counts read the labels again (review R1-C08).
    ref.listen(analysisResultsRevisionProvider, (_, _) => _rebuild(reloadLabels: true));
    ref.listen(analysisProgressProvider, (previous, next) {
      if (previous?.value?.isActive != next.value?.isActive) _rebuild();
    });
    ref.onDispose(() {
      _lyricsTimer?.cancel();
      for (final s in subscriptions) {
        s.cancel();
      }
    });
    // Turning the AI switch off also clears the filters (spec §6.1); build() runs again then.
    return SearchState(isAiEnabled: isAiEnabled);
  }

  Future<void> _loadRecent() async {
    await _lastSave; // A rebuild reads the list only after earlier saves landed.
    final List<String> saved;
    try {
      saved = await _recentStore.load();
    } on Object catch (error) {
      debugPrint('Could not load recent searches: $error');
      return; // Search works without them.
    }
    if (!ref.mounted || _isRecentChanged) return;
    state = state.copyWith(recent: saved);
  }

  void _onSongs(List<Song> songs) {
    _songs = [
      for (final s in songs)
        SearchSong(
          id: s.id,
          title: s.title,
          artist: s.artist,
          album: s.album,
          albumId: s.albumId,
          durationMs: s.durationMs,
          folder: searchFolderOf(s.relativePath),
        ),
    ];
    _loaded.add('songs');
    _rebuild(reloadLabels: true);
  }

  void _onPlaylists(List<PlaylistSummary> playlists) {
    _playlists = playlists;
    _loaded.add('playlists');
    _rebuild();
  }

  void _onFavourites(List<int> ids) {
    _favouriteCount = ids.length;
    _loaded.add('favourites');
    _rebuild();
  }

  void _onLyricLines(List<SearchLyricLine> lines) {
    _lyricLines = lines;
    _loaded.add('lyrics');
    _rebuild();
  }

  void _onError(Object error) => state = state.copyWith(isLoading: false, loadError: error);

  /// Rebuilds the index in the background, then runs the current query again.
  Future<void> _rebuild({bool reloadLabels = false}) async {
    if (!_loaded.containsAll(_parts)) return;
    final generation = ++_rebuildGeneration;
    try {
      if (state.isAiEnabled && (reloadLabels || _labels == null)) {
        _labels = await ref.read(labelsRepositoryProvider).libraryLabels();
      }
      final source = SearchSource(
        songs: _songs,
        playlists: [
          SearchPlaylist(id: null, name: favouritesName, songCount: _favouriteCount),
          for (final p in _playlists)
            SearchPlaylist(id: p.playlist.id, name: p.playlist.name, songCount: p.songCount),
        ],
        labels: state.isAiEnabled ? [...?_labels?.styleCounts, ...?_labels?.languageCounts] : null,
        lyricLines: _lyricLines,
      );
      await _backend.load(source);
      if (!ref.mounted || generation != _rebuildGeneration) return;
      _isIndexReady = true;
      _main = null;
      _lyrics = null;
      state = state.copyWith(
        isLoading: false,
        songsById: {for (final song in _songs) song.id: song},
        languageFilterCounts: _languageFilterCounts(),
        browseBy: () => state.isAiEnabled ? _browseBy() : null,
      );
      _search();
    } catch (error) {
      if (ref.mounted) _onError(error);
    }
  }

  Map<String, int> _languageFilterCounts() {
    final counts = {
      for (final label in _labels?.languageCounts ?? const <LabelCount>[])
        label.label: label.songCount,
    };
    return {for (final code in searchLanguageFilterCodes) code: counts[code] ?? 0};
  }

  BrowseBy? _browseBy() {
    final labels = _labels;
    if (labels == null) return null;
    return BrowseBy(
      styles: labels.styleCounts.take(browseStyleChipCount).toList(),
      languages: [
        for (final language in labels.languageCounts)
          if (language.songCount >= browseLanguageMinSongs) language,
      ],
      analysedSongCount: labels.stylesBySongId.length,
      songCount: _songs.length,
      isAnalysisActive: ref.read(analysisProgressProvider).value?.isActive ?? false,
    );
  }

  bool _passesFilters(int songId, Set<String> filters) {
    if (filters.isEmpty) return true;
    final language = _labels?.languageBySongId[songId];
    return language != null && filters.contains(language);
  }

  /// Asks the backend for the current query: the main results at once, the lyrics after the
  /// tuned pause (each key press restarts it).
  void _search() {
    _lyricsTimer?.cancel();
    if (!_isIndexReady) return;
    final query = state.query;
    if (!state.hasQuery) {
      _main = null;
      _lyrics = null;
      state = _filtered(state);
      return;
    }
    final request = SearchRequest(query);
    if (_main?.request != request) {
      _backend.search(request).then(_onResults, onError: _onError);
    }
    final lyricsRequest = SearchRequest(query, isLyrics: true);
    state = _filtered(state);
    if (_lyrics?.request == lyricsRequest) return;
    _lyricsTimer = Timer(
      Duration(milliseconds: _tuning.lyricsDelayMs),
      () => _backend.search(lyricsRequest).then(_onResults, onError: _onError),
    );
  }

  /// Keeps answers for the query still typed; older ones are dropped.
  void _onResults(SearchResults? results) {
    if (results == null || !ref.mounted) return;
    if (results.request.query != state.query) return;
    if (results.request.isLyrics) {
      _lyrics = results;
    } else {
      _main = results;
    }
    state = _filtered(state);
  }

  /// [next] with the latest answers, through the language filters.
  SearchState _filtered(SearchState next) {
    if (!next.showsResults) {
      return next.copyWith(
        groups: const {},
        lyricsSearch: LyricsSearch.idle,
        lyricHits: const [],
        fixedQuery: () => null,
      );
    }
    bool passes(int songId) => _passesFilters(songId, next.languageFilters);
    if (!next.hasQuery) {
      // Filters alone: the songs that match them, by title.
      final songs = [
        for (final song in _songs)
          if (passes(song.id))
            FuzzyHit(
              doc: SearchDoc(
                kind: SearchKind.song,
                key: '${song.id}',
                fields: [SearchField(song.title, SearchFieldRole.main)],
              ),
              step: MatchStep.wordStart,
              score: 0,
              matches: const [],
              fixes: const [],
            ),
      ];
      return next.copyWith(
        groups: songs.isEmpty ? const {} : {SearchKind.song: songs},
        lyricsSearch: LyricsSearch.idle,
        lyricHits: const [],
        fixedQuery: () => null,
      );
    }
    // The main results stay until the next ones arrive (a moment while typing); lyrics show only
    // for the text typed now.
    final main = _main;
    final lyricsAnswer = _lyrics?.request.query == next.query ? _lyrics : null;
    var groups = main?.groups ?? const <SearchKind, List<FuzzyHit>>{};
    var lyrics = lyricsAnswer?.groups ?? const <SearchKind, List<FuzzyHit>>{};
    if (next.hasFilters) {
      groups = filterSongHits(groups, passes);
      lyrics = filterSongHits(lyrics, passes);
    }
    final lyricHits = lyrics[SearchKind.lyric] ?? const <FuzzyHit>[];
    final String? fixedQuery;
    if (groups.isNotEmpty) {
      fixedQuery = fixedQueryOf(groups.values.first.first, main!.request.query);
    } else if (lyricHits.isNotEmpty) {
      fixedQuery = fixedQueryOf(lyricHits.first, next.query);
    } else {
      fixedQuery = null;
    }
    return next.copyWith(
      groups: groups,
      lyricsSearch: lyricsAnswer == null ? LyricsSearch.searching : LyricsSearch.done,
      lyricHits: lyricHits,
      fixedQuery: () => fixedQuery,
    );
  }

  void setQuery(String query) {
    if (query == state.query) return;
    state = state.copyWith(query: query, expandedGroups: const {});
    _search();
  }

  void toggleLanguageFilter(String code) {
    final filters = {...state.languageFilters};
    if (!filters.remove(code)) filters.add(code);
    state = state.copyWith(languageFilters: filters);
    _refilter();
  }

  void clearFilters() {
    state = state.copyWith(languageFilters: const {});
    _refilter();
  }

  void _refilter() {
    if (_isIndexReady) state = _filtered(state);
  }

  void toggleGroup(SearchKind kind) {
    final expanded = {...state.expandedGroups};
    if (!expanded.remove(kind)) expanded.add(kind);
    state = state.copyWith(expandedGroups: expanded);
  }

  /// Saves the current text as a recent search (Enter, or a tap on a result).
  void rememberQuery() {
    final query = state.query;
    _showRecent(addRecentSearch(state.recent, query, maxCount: maxRecentSearches));
    _save((store) => store.add(query, maxCount: maxRecentSearches));
  }

  void removeRecent(String query) => _setRecent([
    for (final r in state.recent)
      if (r != query) r,
  ]);

  /// Clears every recent search and returns them for "Undo".
  List<String> clearRecent() {
    final cleared = state.recent;
    _setRecent(const []);
    return cleared;
  }

  void restoreRecent(List<String> recent) => _setRecent(recent);

  void _setRecent(List<String> recent) {
    _showRecent(recent);
    // The saved list is rebuilt oldest first, so it ends in the same order.
    _save((store) async {
      await store.clear();
      for (final query in recent.reversed) {
        await store.add(query, maxCount: maxRecentSearches);
      }
    });
  }

  void _showRecent(List<String> recent) {
    _isRecentChanged = true;
    state = state.copyWith(recent: recent);
  }

  void _save(Future<void> Function(SavedRecentSearches store) change) {
    final store = _recentStore;
    _lastSave = _lastSave
        .then((_) => change(store))
        .catchError((Object error) => debugPrint('Could not save recent searches: $error'));
  }

  /// Plays the song results from the tapped one.
  void playSongResult(String songKey) {
    final songs = state.groups[SearchKind.song] ?? const [];
    final ids = [for (final hit in songs) int.parse(hit.doc.key)];
    final startIndex = ids.indexOf(int.parse(songKey));
    if (startIndex < 0) return;
    rememberQuery();
    ref.read(searchActionsProvider).onPlaySongs(ids, startIndex: startIndex);
  }

  /// Plays a Lyrics result's song from its line.
  void playLyricResult(FuzzyHit line) {
    rememberQuery();
    ref.read(searchActionsProvider).onPlayFromLyricLine(line.doc.songId!, line.doc.startMs);
  }

  /// The label behind a Browse by chip or a label result.
  (LabelKind, String) labelOf(String key) => parseLabelKey(key);
}

final searchViewModelProvider = NotifierProvider.autoDispose
    .family<SearchViewModel, SearchState, String>(SearchViewModel.new);
