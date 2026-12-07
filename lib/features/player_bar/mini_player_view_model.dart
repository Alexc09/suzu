import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/mini_player.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../platform/models.dart';
import '../../platform/artwork_cache.dart';
import '../../platform/providers.dart';

/// Cover size asked from the library for the 44 dp mini player cover (about 3× for sharp
/// phone screens).
const int miniPlayerArtworkPx = 144;

/// Maps the player's state and the current song's row to what the mini player shows. Null
/// when nothing is in the queue (the shell then hides the mini player).
class MiniPlayerViewModel extends Notifier<MiniPlayerViewState?> {
  Song? _song;
  Uint8List? _artwork;
  int? _loadingSongId;
  int _loads = 0;
  ProviderSubscription<AsyncValue<Uint8List?>>? _cover;

  @override
  MiniPlayerViewState? build() {
    final player = ref.read(playerServiceProvider);
    final subscription = player.states.listen(_onPlayerState);
    ref.onDispose(subscription.cancel);
    // Edit tags can change the playing song's title and artist while it goes on playing.
    final songsChanged = ref
        .read(libraryRepositoryProvider)
        .watchSongsChanged()
        .listen((_) => _reloadSong());
    ref.onDispose(songsChanged.cancel);
    scheduleMicrotask(() {
      if (ref.mounted) _onPlayerState(player.state);
    });
    return null;
  }

  void _onPlayerState(PlayerState playerState) {
    final songId = playerState.currentSongId;
    if (songId == null) {
      _song = null;
      state = null;
      return;
    }
    if (_song?.id != songId) {
      if (_loadingSongId != songId) unawaited(_loadSong(songId));
      return;
    }
    state = _viewState(_song!, playerState);
  }

  void _reloadSong() {
    final songId = ref.read(playerServiceProvider).state.currentSongId;
    if (songId != null) unawaited(_loadSong(songId));
  }

  Future<void> _loadSong(int songId) async {
    _loadingSongId = songId;
    final load = ++_loads;
    final rows = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
    if (!ref.mounted || load != _loads) return;
    if (rows.isEmpty) {
      throw StateError('The playing song $songId is not in the library.');
    }
    final song = rows.single;
    // The shared cache gives null without music access; the library screens say why.
    final artwork = await ref
        .read(artworkCacheProvider)
        .load(song.mediaStoreId, miniPlayerArtworkPx);
    if (!ref.mounted || load != _loads) return;
    _song = song;
    _artwork = artwork;
    _loadingSongId = null;
    state = _viewState(song, ref.read(playerServiceProvider).state);
    _followCover(song);
  }

  /// A changed cover is forgotten by the shared cache only after the song's row changed.
  void _followCover(Song song) {
    _cover?.close();
    _cover = ref.listen(
      artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: miniPlayerArtworkPx)),
      (_, cover) {
        if (cover.isLoading || !cover.hasValue || _song?.id != song.id) return;
        _artwork = cover.value;
        state = _viewState(_song!, ref.read(playerServiceProvider).state);
      },
    );
  }

  MiniPlayerViewState _viewState(Song song, PlayerState playerState) =>
      MiniPlayerViewState(
        songKey: '${song.id}',
        title: song.title,
        artist: song.artist,
        artworkBytes: _artwork,
        isPlaying: playerState.isPlaying,
        progress: playerState.durationMs <= 0
            ? 0
            : playerState.positionMs / playerState.durationMs,
      );

  Future<void> playPause() {
    final player = ref.read(playerServiceProvider);
    return player.state.isPlaying ? player.pause() : player.play();
  }

  Future<void> skipNext() => ref.read(playerServiceProvider).skipToNext();

  Future<void> skipPrevious() =>
      ref.read(playerServiceProvider).skipToPrevious();
}

final miniPlayerViewModelProvider =
    NotifierProvider<MiniPlayerViewModel, MiniPlayerViewState?>(
      MiniPlayerViewModel.new,
    );
