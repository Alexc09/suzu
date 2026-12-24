import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/folder_name.dart';
import '../../data/analysis/analysis_running.dart';
import '../../data/config/tuning.dart';
import '../../data/database/app_database.dart';
import '../../data/logic/fuzzy_search.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/search.dart';
import '../../data/logic/sort_text.dart';
import '../../data/providers.dart';
import '../../core/settings/ai_enabled.dart';
import '../../data/repositories/playlist_repository.dart';
import '../../data/repositories/song_facts_repository.dart' show LibraryFacts;
import '../../data/settings/recent_searches_store.dart';
import '../../data/settings/settings_providers.dart';
import '../../data/smart_playlist_providers.dart';
import 'search_actions.dart';
import 'search_backend.dart';
import 'search_blocks.dart';
import 'search_engine.dart';
import 'search_lyrics_source.dart';
import 'search_state.dart';

export 'search_state.dart';

/// How many recent searches are kept (spec §6.6).
const int maxRecentSearches = 6;

/// Browse by shows the 8 biggest style groups (spec §4.9).
const int browseStyleChipCount = 8;

/// Browse by shows languages sung on at least this many songs (spec §4.9).
const int browseLanguageMinSongs = 5;

/// Blocks alone (nothing typed) show this many songs before "See all": the songs are the whole
/// answer (design tonal-search.js `cap`).
const int blockSongsShown = 20;

/// How many covers an album result tries, in song order, to find one that has art.
const int albumCoverTries = 4;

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
  LibraryLabels? _labels;
  SearchLabelSets? _labelSets;
  List<SearchListEntry> _soundMixes = const [];
  List<SearchListEntry> _smartPlaylists = const [];
  List<SearchSong> _songs = const [];
  List<PlaylistSummary> _playlists = const [];
  List<SearchLyricLine> _lyricLines = const [];

  /// [_songs] A to Z, sorted when blocks alone first need it.
  List<SearchSong>? _songsByTitle;
  int _favouriteCount = 0;
  int _rebuildGeneration = 0;

  /// What [_loadAiParts] must load again before the next index.
  bool _areLabelsStale = true;
  bool _areSmartPlaylistsStale = true;
  final Set<String> _loaded = {};
  static const _parts = {'songs', 'playlists', 'favourites', 'lyrics'};

  /// Counts the indexes; an answer from an earlier one never replaces a newer one.
  int _indexRevision = 0;

  /// The latest answers, before the language filters.
  _Answer? _main;
  _Answer? _lyrics;
  Timer? _lyricsTimer;

  /// Lives as long as this page: [build] watches it.
  late SearchBackend _backend;
  SearchTuning get _tuning => ref.read(tuningProvider).search;

  late SavedRecentSearches _recentStore;

  /// Saves run one after another, so a later change never lands before an earlier one.
  Future<void> _lastSave = Future.value();

  /// True once the user changed the recent searches; the saved list then no longer replaces
  /// what the screen shows.
  bool _isRecentChanged = false;

  @override
  SearchState build() {
    final isAiEnabled = ref.watch(aiEnabledProvider);
    _backend = ref.watch(searchBackendProvider);
    _loaded.clear();
    _isIndexReady = false;
    _rebuildGeneration++; // A load from before this build must not land in the new state.
    _indexRevision++;
    _areLabelsStale = true;
    _areSmartPlaylistsStale = true;
    _main = null;
    _lyrics = null;
    _isRecentChanged = false;
    _recentStore = ref.read(savedRecentSearchesProvider);
    // A restore replaced the settings file. The earlier store would write its own copy of every
    // setting over it with the next search.
    ref.listen(savedRecentSearchesProvider, (_, store) {
      _recentStore = store;
      _isRecentChanged = false;
      _loadRecent();
    });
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
    // A smart playlist was made, renamed, changed or deleted. (The first index takes them along.)
    ref.listen(smartPlaylistsProvider, (previous, next) {
      if (!(previous?.hasValue ?? false) || !next.hasValue) return;
      // Riverpod tells listeners before the providers built on this one: read at once, those
      // still answer with the old lists.
      scheduleMicrotask(() {
        if (ref.mounted && state.isAiEnabled) _rebuild(reloadSmartPlaylists: true);
      });
    });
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

  /// In Library's order by title (`sortSongs`).
  static List<SearchSong> _sortedByTitle(List<SearchSong> songs) {
    final keyed = [for (final song in songs) (song: song, text: sortText(song.title))];
    keyed.sort((a, b) {
      if (a.text.isEmpty != b.text.isEmpty) return a.text.isEmpty ? 1 : -1;
      final byTitle = compareSortText(a.text, b.text);
      return byTitle != 0 ? byTitle : a.song.id.compareTo(b.song.id);
    });
    return [for (final (:song, text: _) in keyed) song];
  }

  void _onSongs(List<Song> songs) {
    _songsByTitle = null;
    _songs = [
      for (final s in songs)
        SearchSong(
          id: s.id,
          title: s.title,
          artist: s.artist,
          album: s.album,
          albumId: s.albumId,
          durationMs: s.durationMs,
          folder: folderName(s.relativePath),
          mediaStoreId: s.mediaStoreId,
        ),
    ];
    if (_isIndexReady) _dropGoneSongs();
    _loaded.add('songs');
    _rebuild(reloadLabels: true);
  }

  /// Takes deleted songs out of the results at once; the next index can take a while.
  void _dropGoneSongs() {
    final presentIds = {for (final song in _songs) song.id};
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

  void _onError(Object error) => state = state.copyWith(isLoading: false, loadError: () => error);

  /// Rebuilds the index in the background, then runs the current query again.
  Future<void> _rebuild({bool reloadLabels = false, bool reloadSmartPlaylists = false}) async {
    if (reloadLabels) _areLabelsStale = true;
    if (reloadLabels || reloadSmartPlaylists) _areSmartPlaylistsStale = true;
    if (!_loaded.containsAll(_parts)) return;
    final generation = ++_rebuildGeneration;
    bool isSuperseded() => !ref.mounted || generation != _rebuildGeneration;
    try {
      if (state.isAiEnabled) {
        await _loadAiParts(isSuperseded);
        if (isSuperseded()) return;
      }
      final isAi = state.isAiEnabled;
      final source = SearchSource(
        songs: _songs,
        playlists: [
          SearchPlaylist(
            id: null,
            name: favouritesName,
            songCount: _favouriteCount,
            kind: SearchListKind.favourites,
          ),
          if (isAi)
            for (final list in _smartPlaylists)
              SearchPlaylist(
                id: list.id,
                name: list.name,
                songCount: list.songCount,
                kind: SearchListKind.smartPlaylist,
              ),
          if (isAi)
            for (final mix in _soundMixes)
              SearchPlaylist(
                id: mix.id,
                name: mix.name,
                songCount: mix.songCount,
                kind: SearchListKind.soundMix,
              ),
          for (final p in _playlists)
            SearchPlaylist(id: p.playlist.id, name: p.playlist.name, songCount: p.songCount),
        ],
        lyricLines: _lyricLines,
      );
      await _backend.load(source);
      if (isSuperseded()) return;
      _isIndexReady = true;
      _indexRevision++;
      state = state.copyWith(
        isLoading: false,
        loadError: () => null,
        songsById: {for (final song in _songs) song.id: song},
        labelSets: () => state.isAiEnabled ? _labelSets : null,
        browseBy: () => state.isAiEnabled ? _browseBy() : null,
      );
      _search();
    } catch (error) {
      if (!isSuperseded()) _onError(error);
    }
  }

  /// Loads what is stale: the labels and each label's songs after the user's fixes, and the lists
  /// other features make (sound mixes, smart playlists). A list that fails to load is left out.
  /// Once [isSuperseded], the newer rebuild loads what is still stale.
  Future<void> _loadAiParts(bool Function() isSuperseded) async {
    final actions = ref.read(searchActionsProvider);
    Future<List<SearchListEntry>> load(Future<List<SearchListEntry>> Function()? loader) async {
      if (loader == null) return const [];
      try {
        return await loader();
      } on Object catch (error) {
        debugPrint('Search could not load a list group: $error');
        return const [];
      }
    }

    if (_areLabelsStale) {
      final LibraryFacts facts = await ref.read(searchLibraryFactsProvider)();
      if (isSuperseded()) return;
      final soundMixes = await load(actions.loadSoundMixes);
      if (isSuperseded()) return;
      _labels = facts.labels;
      _labelSets = SearchLabelSets.fromFacts(facts);
      _soundMixes = soundMixes;
      _areLabelsStale = false;
    }
    if (_areSmartPlaylistsStale) {
      final smartPlaylists = await load(actions.loadSmartPlaylists);
      if (isSuperseded()) return;
      _smartPlaylists = smartPlaylists;
      _areSmartPlaylistsStale = false;
    }
  }

  /// Media store ids of an album's first songs, for its cover (design: the first song's cover
  /// that has one).
  List<int> albumCoverIds(String album) => [
    for (final song in _songs)
      if (song.album.trim() == album && song.mediaStoreId != null) song.mediaStoreId!,
  ].take(albumCoverTries).toList();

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

  /// The songs that pass [next]'s blocks; null when no block is on.
  Set<int>? _blockSongIds(SearchState next) {
    if (!next.hasBlocks) return null;
    final sets = _labelSets ?? SearchLabelSets.empty;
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
        for (final song in _songsByTitle ??= _sortedByTitle(_songs))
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
    if (pinIndex >= 0) await labels.unpin(LabelKind.language, code);
    final fixId = await labels.addFix(
      UserLabelFix(
        songId: null,
        field: LabelField.language,
        action: LabelFixAction.hide,
        value: code,
      ),
    );
    if (ref.mounted) unawaited(_rebuild(reloadLabels: true));
    return () async {
      await labels.removeFix(fixId);
      if (pinIndex >= 0) await labels.pinAt(LabelKind.language, code, pinIndex);
      if (ref.mounted) unawaited(_rebuild(reloadLabels: true));
    };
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

  /// Undo of [clearRecent]. Its message outlives the page: then the searches are only saved.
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
    if (ref.mounted) state = state.copyWith(recent: recent);
  }

  void _save(Future<void> Function(SavedRecentSearches store) change) {
    final store = _recentStore;
    _lastSave = _lastSave
        .then((_) => change(store))
        .catchError((Object error) => debugPrint('Could not save recent searches: $error'));
  }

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

/// Loads every song's tags after the user's fixes (a background isolate); tests swap in one on
/// their own thread.
final searchLibraryFactsProvider = Provider<Future<LibraryFacts> Function()>(
  (ref) => ref.watch(songFactsRepositoryProvider).libraryFacts,
);

final searchViewModelProvider = NotifierProvider.autoDispose
    .family<SearchViewModel, SearchState, String>(SearchViewModel.new);
