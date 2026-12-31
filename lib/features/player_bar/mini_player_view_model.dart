import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/mini_player.dart';
import '../../core/widgets/song_cover.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../platform/models.dart';
import '../../platform/artwork_cache.dart';
import '../../platform/providers.dart';
import 'player_controller.dart';

/// Cover size asked from the library for the 44 dp mini player cover (about 3× for sharp
/// phone screens).
const int miniPlayerArtworkPx = 144;

/// Maps the player's state and the rows of the current song and its neighbours in the queue to what
/// the mini player shows. Null when nothing is in the queue (the shell then hides the mini player).
class MiniPlayerViewModel extends Notifier<MiniPlayerViewState?> {
  /// The rows of the current song and the ones next to it; null for one the library does not have.
  final Map<int, Song?> _songs = {};

  /// The songs whose rows are being read. Only the last read counts: it asks for all that is missing.
  Set<int> _loadingIds = const {};
  int _loads = 0;
  bool _areRowsStale = false;

  /// The loaded covers of the songs in [_songs]; a song without one has a default cover here.
  final Map<int, CoverArt> _covers = {};
  final Map<int, ProviderSubscription<AsyncValue<Uint8List?>>> _coverLoads = {};

  /// The last shown cover. It stays until the next song's own is loaded, or is known to be missing.
  CoverArt? _shownCover;

  /// How far through the song, 0–1. Not part of the state: it changes every 500 ms while music
  /// plays, and what watches the state would be built again each time.
  ValueListenable<double> get progress => _progress;
  final ValueNotifier<double> _progress = ValueNotifier(0);

  @override
  MiniPlayerViewState? build() {
    final player = ref.read(playerServiceProvider);
    // Listens to the player first, so it knows the song heard before when this asks for it.
    ref.read(playerControllerProvider.notifier);
    final subscription = player.states.listen(_onPlayerState);
    ref.onDispose(subscription.cancel);
    // Edit tags can change the playing song's title and artist while it goes on playing.
    final songsChanged = ref
        .read(libraryRepositoryProvider)
        .watchSongsChanged()
        .listen((_) => _reloadSongs());
    ref.onDispose(songsChanged.cancel);
    scheduleMicrotask(() {
      if (ref.mounted) _onPlayerState(player.state);
    });
    return null;
  }

  void _onPlayerState(PlayerState playerState) {
    if (playerState.currentSongId == null) {
      // A row or cover that is still loading must not bring the mini player back.
      _loads++;
      _loadingIds = const {};
      _keepOnly(const {});
      _shownCover = null;
      state = null;
      return;
    }
    final wanted = _wantedIds(playerState);
    final missing = _areRowsStale ? wanted : wanted.difference(_songs.keys.toSet());
    if (!_loadingIds.containsAll(missing)) unawaited(_loadSongs(missing));
    _show(playerState);
  }

  Set<int> _wantedIds(PlayerState playerState) => {
    ?playerState.currentSongId,
    if (_nextIndex(playerState) case final index?) playerState.queueSongIds[index],
    ?_previous(playerState)?.songId,
  };

  // As the player's own skips: Repeat one does not hold them, only Repeat all goes round.
  static int? _nextIndex(PlayerState playerState) {
    final index = playerState.currentIndex;
    if (index < playerState.queueSongIds.length - 1) return index + 1;
    return playerState.repeatMode == RepeatMode.all ? 0 : null;
  }

  /// Where a swipe back goes: the song before in the queue; from its first song the one heard before
  /// it, which has no [index] here, or else round to the last one with Repeat all.
  ({int songId, int? index})? _previous(PlayerState playerState) {
    final PlayerState(queueSongIds: queue, :currentIndex) = playerState;
    if (currentIndex > 0) return (songId: queue[currentIndex - 1], index: currentIndex - 1);
    final heardId = ref.read(playerControllerProvider.notifier).heardBeforeId;
    final goesRound = playerState.repeatMode == RepeatMode.all;
    if (goesRound && (heardId == null || heardId == queue.last)) {
      return (songId: queue.last, index: queue.length - 1);
    }
    return heardId == null ? null : (songId: heardId, index: null);
  }

  void _reloadSongs() {
    final playerState = ref.read(playerServiceProvider).state;
    _areRowsStale = true;
    if (playerState.currentSongId != null) unawaited(_loadSongs(_wantedIds(playerState)));
  }

  Future<void> _loadSongs(Set<int> songIds) async {
    _loadingIds = songIds;
    final load = ++_loads;
    final rows = await ref.read(libraryRepositoryProvider).songsByIds(songIds);
    if (!ref.mounted || load != _loads) return;
    _loadingIds = const {};
    _areRowsStale = false;
    final loaded = {for (final row in rows) row.id: row};
    for (final songId in songIds) {
      _songs[songId] = loaded[songId];
    }
    final playerState = ref.read(playerServiceProvider).state;
    _keepOnly(_wantedIds(playerState));
    loaded.values.where((song) => _songs.containsKey(song.id)).forEach(_followCover);
    _onPlayerState(playerState);
    final currentId = playerState.currentSongId;
    if (songIds.contains(currentId) && loaded[currentId] == null) {
      throw StateError('The playing song $currentId is not in the library.');
    }
  }

  void _keepOnly(Set<int> songIds) {
    _songs.removeWhere((songId, _) => !songIds.contains(songId));
    _covers.removeWhere((songId, _) => !songIds.contains(songId));
    _coverLoads.removeWhere((songId, load) {
      if (songIds.contains(songId)) return false;
      load.close();
      return true;
    });
  }

  /// A changed cover is forgotten by the shared cache only after the song's row changed.
  void _followCover(Song song) {
    _coverLoads.remove(song.id)?.close();
    _coverLoads[song.id] = ref.listen(
      artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: miniPlayerArtworkPx)),
      (_, cover) {
        // The shared cache gives null without music access; the library screens say why. A cover
        // that can't be loaded counts as none.
        if (cover.isLoading && !cover.hasError) return;
        _covers[song.id] = _coverArt(song, cover.value);
        _show(ref.read(playerServiceProvider).state);
      },
      fireImmediately: true,
    );
  }

  static CoverArt _coverArt(Song song, Uint8List? artworkBytes) =>
      CoverArt(seedKey: '${song.id}', title: song.title, artworkBytes: artworkBytes);

  void _show(PlayerState playerState) {
    final song = _songs[playerState.currentSongId];
    if (song == null) return;
    // The first song: the mini player comes with its cover, not with the default one before it.
    final cover = _shownCover = _covers[song.id] ?? _shownCover;
    if (cover == null) return;
    // As the bar of Now playing: the library may know the length before the player does.
    final durationMs = playerState.durationMs > 0 ? playerState.durationMs : song.durationMs;
    _progress.value = durationMs <= 0 ? 0 : playerState.positionMs / durationMs;
    final nextIndex = _nextIndex(playerState);
    final previous = _previous(playerState);
    final previousSong = _songs[previous?.songId];
    final shown = MiniPlayerViewState(
      cover: cover,
      title: song.title,
      artist: song.artist,
      isPlaying: playerState.isPlaying,
      next: _neighbour(nextIndex == null ? null : _songs[playerState.queueSongIds[nextIndex]]),
      previous: _neighbour(previousSong),
      hasNext: nextIndex != null,
      // A song heard before can be gone from the phone by now.
      hasPrevious: previous?.index != null || previousSong != null && !previousSong.isMissing,
    );
    if (shown != state) state = shown;
  }

  MiniPlayerSong? _neighbour(Song? song) {
    if (song == null) return null;
    return MiniPlayerSong(
      cover: _covers[song.id] ?? _coverArt(song, null),
      title: song.title,
      artist: song.artist,
    );
  }

  Future<void> playPause() {
    final player = ref.read(playerServiceProvider);
    return player.state.isPlaying ? player.pause() : player.play();
  }

  Future<void> skipNext() => ref.read(playerServiceProvider).skipToNext();

  Future<void> skipPrevious() => ref.read(playerServiceProvider).skipToPrevious();

  /// To the song before, however far this one is ([_previous]).
  Future<void> swipeToPrevious() async {
    final player = ref.read(playerServiceProvider);
    switch (_previous(player.state)) {
      case (songId: _, :final int index):
        await player.skipToIndex(index);
      case (:final songId, index: null):
        await ref.read(playerControllerProvider.notifier).playBeforeFirst(songId);
      case null:
    }
  }
}

final miniPlayerViewModelProvider = NotifierProvider<MiniPlayerViewModel, MiniPlayerViewState?>(
  MiniPlayerViewModel.new,
);
