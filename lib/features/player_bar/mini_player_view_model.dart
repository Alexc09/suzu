import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/mini_player.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../platform/models.dart';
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

  @override
  MiniPlayerViewState? build() {
    final player = ref.read(playerServiceProvider);
    final subscription = player.states.listen(_onPlayerState);
    ref.onDispose(subscription.cancel);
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
      unawaited(_loadSong(songId));
      return;
    }
    state = _viewState(_song!, playerState);
  }

  Future<void> _loadSong(int songId) async {
    if (_loadingSongId == songId) return;
    _loadingSongId = songId;
    final rows = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
    if (!ref.mounted || _loadingSongId != songId) return;
    if (rows.isEmpty) {
      throw StateError('The playing song $songId is not in the library.');
    }
    final song = rows.single;
    Uint8List? artwork;
    try {
      artwork = await ref
          .read(libraryServiceProvider)
          .loadArtwork(song.mediaStoreId, miniPlayerArtworkPx);
    } on AudioPermissionDeniedException {
      artwork =
          null; // Without music access the default cover shows; the library screens say why.
    }
    if (!ref.mounted || _loadingSongId != songId) return;
    _song = song;
    _artwork = artwork;
    _loadingSongId = null;
    state = _viewState(song, ref.read(playerServiceProvider).state);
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
