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

/// Cover size asked from the library for the 44 dp mini player cover (about 3× for sharp
/// phone screens).
const int miniPlayerArtworkPx = 144;

/// Maps the player's state and the current song's row to what the mini player shows. Null
/// when nothing is in the queue (the shell then hides the mini player).
class MiniPlayerViewModel extends Notifier<MiniPlayerViewState?> {
  Song? _song;

  /// The last loaded cover. It stays until the next song's own is loaded, or is known to be missing.
  CoverArt? _shownCover;
  int? _loadingSongId;
  int _loads = 0;
  ProviderSubscription<AsyncValue<Uint8List?>>? _coverLoad;

  /// How far through the song, 0–1. Not part of the state: it changes every 500 ms while music
  /// plays, and what watches the state would be built again each time.
  ValueListenable<double> get progress => _progress;
  final ValueNotifier<double> _progress = ValueNotifier(0);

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
      // A cover that is still loading must not bring the mini player back.
      _loads++;
      _loadingSongId = null;
      _song = null;
      _shownCover = null;
      _coverLoad?.close();
      state = null;
      return;
    }
    // Back on the shown song while another one still loads: that load must not win.
    final isLoadingAnother = _loadingSongId != null && _loadingSongId != songId;
    if (_song?.id != songId || isLoadingAnother) {
      if (_loadingSongId != songId) unawaited(_loadSong(songId));
      return;
    }
    _show(_song!, playerState);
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
    _song = rows.single;
    _loadingSongId = null;
    _show(_song!, ref.read(playerServiceProvider).state);
    _followCover(_song!);
  }

  /// A changed cover is forgotten by the shared cache only after the song's row changed.
  void _followCover(Song song) {
    _coverLoad?.close();
    _coverLoad = ref.listen(
      artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: miniPlayerArtworkPx)),
      (_, cover) {
        // The shared cache gives null without music access; the library screens say why. A cover
        // that can't be loaded counts as none.
        if (cover.isLoading && !cover.hasError || _song?.id != song.id) return;
        _shownCover = CoverArt(seedKey: '${song.id}', title: song.title, artworkBytes: cover.value);
        _show(song, ref.read(playerServiceProvider).state);
      },
      fireImmediately: true,
    );
  }

  void _show(Song song, PlayerState playerState) {
    // The first song: the mini player comes with its cover, not with the default one before it.
    final cover = _shownCover;
    if (cover == null) return;
    // As the bar of Now playing: the library may know the length before the player does.
    final durationMs = playerState.durationMs > 0 ? playerState.durationMs : song.durationMs;
    _progress.value = durationMs <= 0 ? 0 : playerState.positionMs / durationMs;
    final next = MiniPlayerViewState(
      cover: cover,
      title: song.title,
      artist: song.artist,
      isPlaying: playerState.isPlaying,
    );
    if (next != state) state = next;
  }

  Future<void> playPause() {
    final player = ref.read(playerServiceProvider);
    return player.state.isPlaying ? player.pause() : player.play();
  }

  Future<void> skipNext() => ref.read(playerServiceProvider).skipToNext();

  Future<void> skipPrevious() => ref.read(playerServiceProvider).skipToPrevious();
}

final miniPlayerViewModelProvider = NotifierProvider<MiniPlayerViewModel, MiniPlayerViewState?>(
  MiniPlayerViewModel.new,
);
