import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../features/player_bar/song_queue_items.dart';
import '../../platform/player_service.dart';
import '../../platform/providers.dart';

/// Keeps the player off song files that are being replaced (Trim song, Edit tags, a song put back):
/// the file is emptied and written again in place, so a player reading it would break off.
class PlayingFileRelease {
  PlayingFileRelease(this._ref);

  final Ref _ref;

  PlayerService get _player => _ref.read(playerServiceProvider);

  /// Before: if the current song is one of [songIds], the player moves on to the next song that is
  /// not (playing on as it was), or pauses when there is none.
  Future<void> release(Set<int> songIds) async {
    final state = await _player.getState();
    if (!songIds.contains(state.currentSongId)) return;
    final next = state.queueSongIds.indexWhere(
      (id) => !songIds.contains(id),
      state.currentIndex + 1,
    );
    if (next >= 0) {
      await _player.skipToIndex(next);
    } else {
      await _player.pause();
    }
  }

  /// After: if the player still holds one of [songIds] as its current song, its queue is set again
  /// at that song, paused at the start, so it reads the new file.
  Future<void> reload(Set<int> songIds) async {
    try {
      final state = await _player.getState();
      if (!songIds.contains(state.currentSongId)) return;
      final ids = state.queueSongIds;
      final songs = await _ref.read(libraryRepositoryProvider).songsByIds(ids.toSet());
      final ordered = songsInOrder(ids, songs);
      if (ordered.length != ids.length) return;
      await _player.setQueue(
        [for (final song in ordered) queueItemForSong(song)],
        startIndex: state.currentIndex,
        playWhenReady: false,
      );
    } on Object catch (error) {
      // The file is saved; a queue that could not be set again only keeps the old facts shown.
      debugPrint('Could not reload the player after a file changed: $error');
    }
  }
}

final playingFileReleaseProvider = Provider<PlayingFileRelease>(PlayingFileRelease.new);
