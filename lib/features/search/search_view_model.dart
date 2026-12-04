import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/search.dart';
import '../../data/providers.dart';
import '../../core/settings/ai_enabled.dart';
import '../../data/repositories/playlist_repository.dart';
import '../../data/settings/recent_searches_store.dart';
import '../../data/settings/settings_providers.dart';
import 'search_actions.dart';
import 'search_engine.dart';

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
  });

  final List<LabelCount> styles;
  final List<LabelCount> languages;
  final int analysedSongCount;
  final int songCount;

  bool get isAnalysing => analysedSongCount < songCount;
  bool get isEmpty => styles.isEmpty && languages.isEmpty;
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

  /// Results by group, in the page's order. Empty with no query and no filters.
  final Map<SearchKind, List<SearchItem>> groups;
  final Set<SearchKind> expandedGroups;
  final Map<int, SearchSong> songsById;
  final BrowseBy? browseBy;
  final bool isAiEnabled;

  bool get hasQuery => query.trim().isNotEmpty;
  bool get hasFilters => languageFilters.isNotEmpty;

  /// Typing or a filter is on: the page shows results (or "No results") instead of recent
  /// searches and Browse by.
  bool get showsResults => hasQuery || hasFilters;
  bool get hasNoResults => showsResults && !isLoading && groups.isEmpty;

  SearchState copyWith({
    bool? isLoading,
    Object? loadError,
    String? query,
    Set<String>? languageFilters,
    Map<String, int>? languageFilterCounts,
    List<String>? recent,
    Map<SearchKind, List<SearchItem>>? groups,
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
    expandedGroups: expandedGroups ?? this.expandedGroups,
    songsById: songsById ?? this.songsById,
    browseBy: browseBy == null ? this.browseBy : browseBy(),
    isAiEnabled: isAiEnabled ?? this.isAiEnabled,
  );
}

/// The Search tab (spec §4.9): one box over songs, artists, albums, playlists and labels;
/// grouped results; recent searches; and the AI filters and Browse by.
class SearchViewModel extends Notifier<SearchState> {
  SearchViewModel(this.favouritesName);

  /// "Favourites", as the Playlists group shows it.
  final String favouritesName;

  SearchIndex? _index;
  LibraryLabels? _labels;
  List<SearchSong> _songs = const [];
  List<PlaylistSummary> _playlists = const [];
  int _favouriteCount = 0;
  int _rebuildGeneration = 0;
  final Set<String> _loaded = {};
  static const _parts = {'songs', 'playlists', 'favourites'};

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
    _isRecentChanged = false;
    _loadRecent();
    final subscriptions = [
      ref
          .watch(libraryRepositoryProvider)
          .watchPresentSongs()
          .listen(_onSongs, onError: _onError),
      ref
          .watch(playlistRepositoryProvider)
          .watchPlaylists()
          .listen(_onPlaylists, onError: _onError),
      ref
          .watch(favouritesRepositoryProvider)
          .watchFavouriteSongIds()
          .listen(_onFavourites, onError: _onError),
    ];
    ref.onDispose(() {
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

  void _onError(Object error) =>
      state = state.copyWith(isLoading: false, loadError: error);

  /// Rebuilds the index in a background isolate, then runs the current query again.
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
          SearchPlaylist(
            id: null,
            name: favouritesName,
            songCount: _favouriteCount,
          ),
          for (final p in _playlists)
            SearchPlaylist(
              id: p.playlist.id,
              name: p.playlist.name,
              songCount: p.songCount,
            ),
        ],
        labels: state.isAiEnabled
            ? [...?_labels?.styleCounts, ...?_labels?.languageCounts]
            : null,
      );
      final index = await ref.read(searchIndexBuilderProvider)(source);
      if (!ref.mounted || generation != _rebuildGeneration) return;
      _index = index;
      state = _withResults(
        state.copyWith(
          isLoading: false,
          songsById: {for (final song in _songs) song.id: song},
          languageFilterCounts: _languageFilterCounts(),
          browseBy: () => state.isAiEnabled ? _browseBy() : null,
        ),
      );
    } catch (error) {
      if (ref.mounted) _onError(error);
    }
  }

  Map<String, int> _languageFilterCounts() {
    final counts = {
      for (final label in _labels?.languageCounts ?? const <LabelCount>[])
        label.label: label.songCount,
    };
    return {
      for (final code in searchLanguageFilterCodes) code: counts[code] ?? 0,
    };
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
    );
  }

  bool _passesFilters(int songId, Set<String> filters) {
    if (filters.isEmpty) return true;
    final language = _labels?.languageBySongId[songId];
    return language != null && filters.contains(language);
  }

  SearchState _withResults(SearchState next) {
    final index = _index;
    if (index == null || !next.showsResults) {
      return next.copyWith(groups: const {});
    }
    final filter = next.hasFilters
        ? (int songId) => _passesFilters(songId, next.languageFilters)
        : null;
    if (!next.hasQuery) {
      // Filters alone: the songs that match them, by title.
      final songs = [
        for (final song in _songs)
          if (_passesFilters(song.id, next.languageFilters))
            SearchItem(
              kind: SearchKind.song,
              key: '${song.id}',
              text: song.title,
            ),
      ];
      return next.copyWith(
        groups: songs.isEmpty ? const {} : {SearchKind.song: songs},
      );
    }
    return next.copyWith(
      groups: groupHits(index.search(next.query), songFilter: filter),
    );
  }

  void setQuery(String query) {
    if (query == state.query) return;
    state = _withResults(
      state.copyWith(query: query, expandedGroups: const {}),
    );
  }

  void toggleLanguageFilter(String code) {
    final filters = {...state.languageFilters};
    if (!filters.remove(code)) filters.add(code);
    state = _withResults(state.copyWith(languageFilters: filters));
  }

  void clearFilters() =>
      state = _withResults(state.copyWith(languageFilters: const {}));

  void toggleGroup(SearchKind kind) {
    final expanded = {...state.expandedGroups};
    if (!expanded.remove(kind)) expanded.add(kind);
    state = state.copyWith(expandedGroups: expanded);
  }

  /// Saves the current text as a recent search (Enter, or a tap on a result).
  void rememberQuery() {
    final query = state.query;
    _showRecent(
      addRecentSearch(state.recent, query, maxCount: maxRecentSearches),
    );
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
        .catchError(
          (Object error) =>
              debugPrint('Could not save recent searches: $error'),
        );
  }

  /// Plays the song results from the tapped one.
  void playSongResult(String songKey) {
    final songs = state.groups[SearchKind.song] ?? const [];
    final ids = [for (final item in songs) int.parse(item.key)];
    final startIndex = ids.indexOf(int.parse(songKey));
    if (startIndex < 0) return;
    rememberQuery();
    ref.read(searchActionsProvider).onPlaySongs(ids, startIndex: startIndex);
  }

  /// The label behind a Browse by chip or a label result.
  (LabelKind, String) labelOf(String key) => parseLabelKey(key);
}

/// Top-level so the isolate closure captures only [source], never the view model.
Future<SearchIndex> _buildIndexInBackground(SearchSource source) =>
    Isolate.run(() => SearchIndex(buildSearchItems(source)));

/// Builds the search index off the UI thread (folding every title, artist and album). Widget
/// tests swap in a same-thread builder, because a background isolate never finishes inside
/// the test's fake clock.
final searchIndexBuilderProvider =
    Provider<Future<SearchIndex> Function(SearchSource)>(
      (ref) => _buildIndexInBackground,
    );

final searchViewModelProvider = NotifierProvider.autoDispose
    .family<SearchViewModel, SearchState, String>(SearchViewModel.new);
