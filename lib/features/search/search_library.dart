import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/folder_name.dart';
import '../../data/database/app_database.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/sort_text.dart';
import '../../data/providers.dart';
import '../../data/repositories/favourites_repository.dart';
import '../../data/repositories/library_repository.dart';
import '../../data/repositories/playlist_repository.dart';
import '../../data/repositories/song_facts_repository.dart' show LibraryFacts;
import 'search_actions.dart';
import 'search_backend.dart';
import 'search_blocks.dart';
import 'search_engine.dart';
import 'search_lyrics_source.dart';
import 'search_state.dart';

/// Browse by shows the 8 biggest style groups (spec §4.9).
const int browseStyleChipCount = 8;

/// Browse by shows languages sung on at least this many songs (spec §4.9).
const int browseLanguageMinSongs = 5;

/// How many covers an album result tries, in song order, to find one that has art.
const int albumCoverTries = 4;

/// What Search looks through: the songs, playlists, favourites, lyric lines and labels of the
/// library. From [open] until [dispose] it follows their changes and builds [_backend]'s index
/// again after each.
class SearchLibrary {
  SearchLibrary({
    required this._backend,
    required this._favouritesName,
    required this._isAiEnabled,
    required this._loadFacts,
    required this._readActions,
    required this._onSongs,
    required this._onIndexed,
    required this._onError,
  });

  final SearchBackend _backend;

  /// "Favourites", as the Playlists group shows it.
  final String _favouritesName;
  final bool _isAiEnabled;
  final Future<LibraryFacts> Function() _loadFacts;
  final SearchActions Function() _readActions;

  /// [songs] are new; the index is still the one before.
  final void Function() _onSongs;

  /// A new index is ready.
  final void Function() _onIndexed;
  final void Function(Object error) _onError;

  List<StreamSubscription<void>> _subscriptions = const [];
  bool _isDisposed = false;

  List<SearchSong> _songs = const [];

  /// [_songs] A to Z, sorted when first needed.
  List<SearchSong>? _songsByTitle;
  List<PlaylistSummary> _playlists = const [];
  int _favouriteCount = 0;
  List<SearchLyricLine> _lyricLines = const [];
  LibraryLabels? _labels;
  SearchLabelSets? _labelSets;
  List<SearchListEntry> _soundMixes = const [];
  List<SearchListEntry> _smartPlaylists = const [];

  final Set<String> _loaded = {};
  static const _parts = {'songs', 'playlists', 'favourites', 'lyrics'};

  /// What [_loadParts] must load again before the next index.
  bool _areLabelsStale = true;
  bool _areSmartPlaylistsStale = true;
  int _rebuildGeneration = 0;

  List<SearchSong> get songs => _songs;

  /// In Library's order by title (`sortSongs`).
  List<SearchSong> get songsByTitle => _songsByTitle ??= _sortedByTitle(_songs);

  /// Each label's songs; null with AI off or before the first index.
  SearchLabelSets? get labelSets => _labelSets;

  void open({
    required LibraryRepository library,
    required PlaylistRepository playlists,
    required FavouritesRepository favourites,
    required SearchLyricsSource lyrics,
  }) {
    _subscriptions = [
      library.watchPresentSongs().listen(_takeSongs, onError: _onError),
      playlists.watchPlaylists().listen(_takePlaylists, onError: _onError),
      favourites.watchFavouriteSongIds().listen(_takeFavourites, onError: _onError),
      lyrics.watchLines().listen(_takeLyricLines, onError: _onError),
    ];
  }

  /// Also lets go of the big lists: a load still under way keeps this object alive for a while.
  void dispose() {
    _isDisposed = true;
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _songs = const [];
    _songsByTitle = null;
    _lyricLines = const [];
  }

  void _takeSongs(List<Song> songs) {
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
    _onSongs();
    _loaded.add('songs');
    rebuild(reloadLabels: true);
  }

  void _takePlaylists(List<PlaylistSummary> playlists) {
    _playlists = playlists;
    _loaded.add('playlists');
    rebuild();
  }

  void _takeFavourites(List<int> ids) {
    _favouriteCount = ids.length;
    _loaded.add('favourites');
    rebuild();
  }

  void _takeLyricLines(List<SearchLyricLine> lines) {
    _lyricLines = lines;
    _loaded.add('lyrics');
    rebuild();
  }

  /// Builds the index again in the background, once every part is there.
  Future<void> rebuild({bool reloadLabels = false, bool reloadSmartPlaylists = false}) async {
    if (reloadLabels) _areLabelsStale = true;
    if (reloadLabels || reloadSmartPlaylists) _areSmartPlaylistsStale = true;
    if (!_loaded.containsAll(_parts)) return;
    final generation = ++_rebuildGeneration;
    bool isSuperseded() => _isDisposed || generation != _rebuildGeneration;
    try {
      await _loadParts(isSuperseded);
      if (isSuperseded()) return;
      await _backend.load(_source());
      if (isSuperseded()) return;
      _onIndexed();
    } catch (error) {
      if (!isSuperseded()) _onError(error);
    }
  }

  SearchSource _source() => SearchSource(
    songs: _songs,
    playlists: [
      SearchPlaylist(
        id: null,
        name: _favouritesName,
        songCount: _favouriteCount,
        kind: SearchListKind.favourites,
      ),
      for (final list in _smartPlaylists)
        SearchPlaylist(
          id: list.id,
          name: list.name,
          songCount: list.songCount,
          kind: SearchListKind.smartPlaylist,
        ),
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

  /// Loads what is stale: the smart playlists and, with the AI features on, the labels, each
  /// label's songs after the user's fixes and the sound mixes. A list that fails to load is left
  /// out. Once [isSuperseded], the newer rebuild loads what is still stale.
  Future<void> _loadParts(bool Function() isSuperseded) async {
    final actions = _readActions();
    Future<List<SearchListEntry>> load(Future<List<SearchListEntry>> Function()? loader) async {
      if (loader == null) return const [];
      try {
        return await loader();
      } on Object catch (error) {
        debugPrint('Search could not load a list group: $error');
        return const [];
      }
    }

    if (_isAiEnabled && _areLabelsStale) {
      final facts = await _loadFacts();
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

  /// Null with AI off or before the first index.
  BrowseBy? browseBy({required bool isAnalysisActive}) {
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
      isAnalysisActive: isAnalysisActive,
    );
  }

  static List<SearchSong> _sortedByTitle(List<SearchSong> songs) {
    final keyed = [for (final song in songs) (song: song, text: sortText(song.title))];
    keyed.sort((a, b) {
      if (a.text.isEmpty != b.text.isEmpty) return a.text.isEmpty ? 1 : -1;
      final byTitle = compareSortText(a.text, b.text);
      return byTitle != 0 ? byTitle : a.song.id.compareTo(b.song.id);
    });
    return [for (final (:song, text: _) in keyed) song];
  }
}

/// Loads every song's tags after the user's fixes (a background isolate); tests swap in one on
/// their own thread.
final searchLibraryFactsProvider = Provider<Future<LibraryFacts> Function()>(
  (ref) => ref.watch(songFactsRepositoryProvider).libraryFacts,
);
