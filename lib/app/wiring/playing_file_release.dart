import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../features/player_bar/queue_edits.dart';
import '../../features/player_bar/song_queue_items.dart';
import '../../platform/player_service.dart';
import '../../platform/providers.dart';

/// Keeps the player off song files that are being replaced (Trim song, a song put back):
/// the file is emptied and written again in place, so a player reading it would break off. Edit tags
/// leaves the audio as it is, so there Kotlin's `PlayingFileHold` does it and the song goes on.
class PlayingFileRelease {
  PlayingFileRelease(this._ref);

  final Ref _ref;

  PlayerService get _player => _ref.read(playerServiceProvider);
  QueueEdits get _edits => _ref.read(queueEditsProvider);

  /// Before: if the current song is one of [songIds], the player moves on to the next song that is
  /// not (playing on as it was), or pauses when there is none.
  Future<void> release(Set<int> songIds) => _edits.run(() async {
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
  });

  /// After: if the player still holds one of [songIds] as its current song, its queue is set again
  /// at that song, paused at the start, so it reads the new file.
  Future<void> reload(Set<int> songIds) async {
    try {
      await _edits.run(() => _setAgain(songIds));
    } on Object catch (error) {
      // The file is saved; a queue that could not be set again only keeps the old facts shown.
      debugPrint('Could not reload the player after a file changed: $error');
    }
  }

  Future<void> _setAgain(Set<int> songIds) async {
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
  }

  /// After Edit tags: songs of [songIds] in the queue get their new title, artist and album.
  Future<void> showNewTags(Set<int> songIds) async {
    try {
      final queued = (await _player.getState()).queueSongIds.toSet().intersection(songIds);
      if (queued.isEmpty) return;
      final songs = await _ref.read(libraryRepositoryProvider).songsByIds(queued);
      await _player.updateSongFacts([for (final song in songs) queueItemForSong(song)]);
    } on Object catch (error) {
      // The files are saved; only the notification keeps the old title until the next queue.
      debugPrint('Could not show the new tags in the queue: $error');
    }
  }
}

final playingFileReleaseProvider = Provider<PlayingFileRelease>(PlayingFileRelease.new);
