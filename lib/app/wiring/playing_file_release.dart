import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/queue/song_copies.dart';
import '../../data/providers.dart';
import '../../features/player_bar/player_controller.dart';
import '../../features/player_bar/queue_edits.dart';
import '../../features/player_bar/song_queue_items.dart';
import '../../platform/models/player_state.dart';
import '../../platform/player_service.dart';
import '../../platform/providers.dart';

/// Moves the player off a song whose sound changes (Trim song, a song put back), and back to it when
/// the file stayed as it was. Kotlin's `PlayingFileHold` keeps the player off any file while it is
/// written; it alone does for Edit tags, which leaves the sound as it is, so the song goes on.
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

  /// After a scan: as [showNewTags]. At the app's start the last queue may only be coming back, with
  /// the titles from before the scan.
  Future<void> showNewFactsAfterScan(Set<int> songIds) async {
    await _ref.read(playerControllerProvider.notifier).restored;
    if (_ref.mounted) await showNewTags(songIds);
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

  /// [release], and a function that undoes it when the file did not change after all: the player
  /// goes back to the song and the place where it was, playing or paused as before. The song it
  /// went to meanwhile is "Added by you" again, if it was.
  Future<Future<void> Function()> leave(Set<int> songIds) async {
    final before = await _player.getState();
    if (!songIds.contains(before.currentSongId)) return () async {};
    final session = _ref.read(playerControllerProvider);
    await release(songIds);
    final after = await _player.getState();
    return () => _edits.run(() => _goBack(before, after, session));
  }

  Future<void> _goBack(PlayerState before, PlayerState left, PlaybackSession session) async {
    try {
      final now = await _player.getState();
      // The user chose something else meanwhile.
      if (now.currentIndex != left.currentIndex ||
          !listEquals(now.queueSongIds, before.queueSongIds)) {
        return;
      }
      if (left.currentIndex != before.currentIndex) {
        await _player.skipToIndex(before.currentIndex);
        await _player.seekTo(before.positionMs);
        _ref
            .read(playerControllerProvider.notifier)
            .markAgain(copyAt(before.queueSongIds, left.currentIndex), as: session);
      } else if (before.isPlaying && !now.isPlaying) {
        await _player.play();
      }
    } on Object catch (error) {
      // The song is whole; the player only stays where it is.
      debugPrint('Could not go back to the song: $error');
    }
  }
}

final playingFileReleaseProvider = Provider<PlayingFileRelease>(PlayingFileRelease.new);
