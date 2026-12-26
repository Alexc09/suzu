import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/analysis/analysis_running.dart';
import '../../data/config/tuning.dart';
import '../../data/database/app_database.dart';
import '../../data/logic/fuzzy_search.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/search.dart';
import '../../data/providers.dart';
import '../../core/settings/ai_enabled.dart';
import '../../data/settings/settings_providers.dart';
import '../../data/smart_playlist_providers.dart';
import 'recent_searches.dart';
import 'search_actions.dart';
import 'search_backend.dart';
import 'search_blocks.dart';
import 'search_engine.dart';
import 'search_library.dart';
import 'search_lyrics_source.dart';
import 'search_state.dart';

export 'search_library.dart' show searchLibraryFactsProvider;
export 'search_state.dart';

/// Blocks alone (nothing typed) show this many songs before "See all": the songs are the whole
/// answer (design tonal-search.js `cap`).
const int blockSongsShown = 20;

/// The Search tab (spec §4.9): one forgiving box over songs, artists, albums, playlists, labels
/// and lyric lines; grouped results; recent searches; and the AI filters and Browse by. The
/// index lives in [searchBackendProvider] (a background isolate); the lyrics come from
/// [searchLyricsSourceProvider].
///
/// When the library changes, the results shown stay (without songs that are gone) until the
/// answers from the new index are there, so the list keeps its place.
class SearchViewModel extends Notifier<SearchState> {
  SearchViewModel(this.favouritesName);

  /// "Favourites", as the Playlists group shows it.
  final String favouritesName;

  bool _isIndexReady = false;

  /// Counts the indexes; an answer from an earlier one never replaces a newer one.
  int _indexRevision = 0;

  /// The latest answers, before the language filters.
  _Answer? _main;
  _Answer? _lyrics;
  Timer? _lyricsTimer;

  /// Lives as long as this page: [build] watches it.
  late SearchBackend _backend;

  /// Made anew by each [build].
  late SearchLibrary _library;
  SearchTuning get _tuning => ref.read(tuningProvider).search;

  /// Kept when this view model is built again: its saves may still be under way.
  late final _recentSearches = RecentSearches(
    onChanged: (searches) {
      if (ref.mounted) state = state.copyWith(recent: searches);
    },
  );

  @override
  SearchState build() {
    final isAiEnabled = ref.watch(aiEnabledProvider);
    _backend = ref.watch(searchBackendProvider);
    _isIndexReady = false;
    _indexRevision++;
    _main = null;
    _lyrics = null;
    _recentSearches.open(ref.read(savedRecentSearchesProvider));
    // A restore replaced the settings file. The earlier store would write its own copy of every
    // setting over it with the next search.
    ref.listen(savedRecentSearchesProvider, (_, store) => _recentSearches.useStore(store));
    final library = _library = SearchLibrary(
      backend: _backend,
      favouritesName: favouritesName,
      isAiEnabled: isAiEnabled,
      loadFacts: () => ref.read(searchLibraryFactsProvider)(),
      readActions: () => ref.read(searchActionsProvider),
      onSongs: _dropGoneSongs,
      onIndexed: _showIndex,
      onError: _onError,
    );
    library.open(
      library: ref.watch(libraryRepositoryProvider),
      playlists: ref.watch(playlistRepositoryProvider),
      favourites: ref.watch(favouritesRepositoryProvider),
      lyrics: ref.watch(searchLyricsSourceProvider),
    );
    // New AI tags were saved: the Browse by counts read the labels again (review R1-C08).
    ref.listen(analysisResultsRevisionProvider, (_, _) => _library.rebuild(reloadLabels: true));
    // A smart playlist was made, renamed, changed or deleted. (The first index takes them along.)
    ref.listen(smartPlaylistsProvider, (previous, next) {
      if (!(previous?.hasValue ?? false) || !next.hasValue) return;
      // Riverpod tells listeners before the providers built on this one: read at once, those
      // still answer with the old lists.
      scheduleMicrotask(() {
        if (ref.mounted) _library.rebuild(reloadSmartPlaylists: true);
      });
    });
    ref.listen(analysisProgressProvider, (previous, next) {
      if (previous?.value?.isActive != next.value?.isActive) _library.rebuild();
    });
    ref.onDispose(() {
      _lyricsTimer?.cancel();
      library.dispose();
    });
    // Turning the AI switch off also clears the filters (spec §6.1); build() runs again then.
    return SearchState(isAiEnabled: isAiEnabled);
  }

  /// Takes deleted songs out of the results at once; the next index can take a while.
  void _dropGoneSongs() {
    if (!_isIndexReady) return;
    final presentIds = {for (final song in _library.songs) song.id};
    if (state.songsById.keys.every(presentIds.contains)) return;
    state = _filtered(
      state.copyWith(
        songsById: {
          for (final MapEntry(key: id, value: song) in state.songsById.entries)
            if (presentIds.contains(id)) id: song,
        },
      ),
    );
  }

  void _onError(Object error) => state = state.copyWith(isLoading: false, loadError: () => error);

  /// Takes what the new index knows, then runs the current query again.
  void _showIndex() {
    _isIndexReady = true;
    _indexRevision++;
    final isAnalysisActive = ref.read(analysisProgressProvider).value?.isActive ?? false;
    state = state.copyWith(
      isLoading: false,
      loadError: () => null,
      songsById: {for (final song in _library.songs) song.id: song},
      labelSets: () => _library.labelSets,
      browseBy: () => _library.browseBy(isAnalysisActive: isAnalysisActive),
    );
    _search();
  }

  List<int> albumCoverIds(String album) => _library.albumCoverIds(album);

  /// The songs that pass [next]'s blocks; null when no block is on.
  Set<int>? _blockSongIds(SearchState next) {
    if (!next.hasBlocks) return null;
    final sets = _library.labelSets ?? SearchLabelSets.empty;
    return evaluateSearchBlocks(next.blocks, sets.idsOf);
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
    if (!_isCurrent(_main, request)) _ask(request);
    final lyricsRequest = SearchRequest(query, isLyrics: true);
    state = _filtered(state);
    if (_isCurrent(_lyrics, lyricsRequest)) return;
    _lyricsTimer = Timer(Duration(milliseconds: _tuning.lyricsDelayMs), () => _ask(lyricsRequest));
  }

  bool _isCurrent(_Answer? answer, SearchRequest request) =>
      answer != null && answer.revision == _indexRevision && answer.results.request == request;

  /// Keeps an answer for the query still typed, from the index that is still the newest; others
  /// are dropped (a newer question is on its way then).
  void _ask(SearchRequest request) {
    final revision = _indexRevision;
    bool isOutdated() => !ref.mounted || revision != _indexRevision || request.query != state.query;
    _backend
        .search(request)
        .then(
          (results) {
            if (results == null || isOutdated()) return;
            final answer = (results: results, revision: revision);
            request.isLyrics ? _lyrics = answer : _main = answer;
            state = _filtered(state);
          },
          onError: (Object error) {
            if (!isOutdated()) _onError(error);
          },
        );
  }

  /// [next] with the latest answers, through the language filters.
  SearchState _filtered(SearchState next) {
    if (!next.showsResults) {
      return next.copyWith(
        groups: const {},
        isAnswered: false,
        lyricsSearch: LyricsSearch.idle,
        lyricHits: const [],
        fixedQuery: () => null,
      );
    }
    final blockIds = _blockSongIds(next);
    // Answers can be from an index with other songs than the page knows (a song deleted since).
    bool isPresent(int songId) => next.songsById.containsKey(songId);
    bool passes(int songId) => isPresent(songId) && (blockIds == null || blockIds.contains(songId));
    if (!next.hasQuery) {
      // Blocks alone: the songs that pass them, A to Z by title.
      final songs = [
        for (final song in _library.songsByTitle)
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
        isAnswered: true,
        lyricsSearch: LyricsSearch.idle,
        lyricHits: const [],
        fixedQuery: () => null,
      );
    }
    // The main results stay until the next ones arrive (a moment while typing); lyrics show only
    // for the text typed now.
    final main = _main;
    final lyricsAnswer = _lyrics?.results.request.query == next.query ? _lyrics : null;
    final answered = main?.results.groups ?? const <SearchKind, List<FuzzyHit>>{};
    final groups = filterSongHits(answered, passes);
    final lyrics = filterSongHits(lyricsAnswer?.results.groups ?? const {}, passes);
    // When songs have left this answer, only the next one can say that nothing is found.
    final isAnswered =
        main != null &&
        main.results.request.query == next.query &&
        (answered[SearchKind.song] ?? const []).every((hit) => isPresent(int.parse(hit.doc.key)));
    final lyricHits = lyrics[SearchKind.lyric] ?? const <FuzzyHit>[];
    final String? fixedQuery;
    if (groups.isNotEmpty) {
      // A group that matched the words as typed (a sound mix "Calm …") means they need no fix,
      // even when another group only matched a near word ("call"; design review A06).
      final isTypedRight = groups.values.any((hits) => !hits.first.usedTypo);
      fixedQuery = isTypedRight
          ? null
          : fixedQueryOf(groups.values.first.first, main!.results.request.query);
    } else if (lyricHits.isNotEmpty) {
      fixedQuery = fixedQueryOf(lyricHits.first, next.query);
    } else {
      fixedQuery = null;
    }
    return next.copyWith(
      groups: groups,
      isAnswered: isAnswered,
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

  /// Adds a block (a quick chip, a Browse by chip, a suggestion or the picker). A new block of
  /// the same kind as the one before joins with "or", otherwise "and".
  void addBlock(SearchBlockKey key) => _setBlocks(addSearchBlock(state.blocks, key));

  void removeBlock(SearchBlockKey key) => _setBlocks(removeSearchBlock(state.blocks, key));

  /// The picker: a tap adds a label, a tap on a picked one takes it out.
  void toggleBlock(SearchBlockKey key) =>
      state.blocks.any((b) => b.key == key) ? removeBlock(key) : addBlock(key);

  /// Flips "and" ↔ "or" in front of the block at [index].
  void flipJoin(int index) => _setBlocks(flipSearchJoin(state.blocks, index));

  void clearBlocks() => _setBlocks(const []);

  void _setBlocks(List<SearchBlock> blocks) {
    if (identical(blocks, state.blocks)) return;
    state = state.copyWith(blocks: blocks, expandedGroups: const {});
    if (_isIndexReady) state = _filtered(state);
  }

  /// "Hold a language to hide it" (design tonal-styles.js): the same as the label page's "Hide
  /// this label", which also unpins it. Returns the undo, which shows it again and pins it back
  /// where it was.
  Future<Future<void> Function()> hideLanguage(String code) async {
    final labels = ref.read(labelsRepositoryProvider);
    final pinned = await labels.watchPinnedLabels().first;
    final pinIndex = pinned.indexWhere((p) => p.kind == LabelKind.language && p.label == code);
    final fixId = await ref.read(databaseProvider).transaction(() async {
      if (pinIndex >= 0) await labels.unpin(LabelKind.language, code);
      return labels.addFix(
        UserLabelFix(
          songId: null,
          field: LabelField.language,
          action: LabelFixAction.hide,
          value: code,
        ),
      );
    });
    if (ref.mounted) unawaited(_library.rebuild(reloadLabels: true));
    return () async {
      await labels.removeFix(fixId);
      if (pinIndex >= 0) await labels.pinAt(LabelKind.language, code, pinIndex);
      if (ref.mounted) unawaited(_library.rebuild(reloadLabels: true));
    };
  }

  void toggleGroup(SearchKind kind) {
    final expanded = {...state.expandedGroups};
    if (!expanded.remove(kind)) expanded.add(kind);
    state = state.copyWith(expandedGroups: expanded);
  }

  /// Saves the current text as a recent search (Enter, or a tap on a result).
  void rememberQuery() => _recentSearches.add(state.query);

  void removeRecent(String query) => _recentSearches.remove(query);

  /// Clears every recent search and returns them for "Undo".
  List<String> clearRecent() => _recentSearches.clear();

  /// Undo of [clearRecent]. Its message outlives the page: then the searches are only saved.
  void restoreRecent(List<String> recent) => _recentSearches.replaceAll(recent);

  /// Plays the song results from the tapped one, as [listName] ("Playing from"; Search when
  /// null).
  void playSongResult(String songKey, {String? listName}) {
    final songs = state.groups[SearchKind.song] ?? const [];
    final ids = [for (final hit in songs) int.parse(hit.doc.key)];
    final startIndex = ids.indexOf(int.parse(songKey));
    if (startIndex < 0) return;
    rememberQuery();
    ref.read(searchActionsProvider).onPlaySongs(ids, startIndex: startIndex, listName: listName);
  }

  /// Plays a Lyrics result's song from its line.
  void playLyricResult(FuzzyHit line) {
    rememberQuery();
    ref.read(searchActionsProvider).onPlayFromLyricLine(line.doc.songId!, line.doc.startMs);
  }
}

/// A backend's answer and the index it is from ([SearchViewModel._indexRevision]).
typedef _Answer = ({SearchResults results, int revision});

final searchViewModelProvider = NotifierProvider.autoDispose
    .family<SearchViewModel, SearchState, String>(SearchViewModel.new);
