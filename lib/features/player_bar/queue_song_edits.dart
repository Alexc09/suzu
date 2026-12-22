import 'dart:math';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../platform/player_service.dart';
import 'clear_added_songs.dart';
import 'playback_session.dart';
import 'shuffle_work.dart';
import 'song_queue_items.dart';

/// Play next, Add to end of queue, Clear and Remove, each with its undo: the part of
/// `PlayerController` that changes single songs of the queue and their "added" marks.
mixin QueueSongEdits on Notifier<PlaybackSession> {
  PlayerService get player;

  /// What the user adds while the order of the list asked for last is worked out.
  AddedMeanwhile get addedMeanwhile;

  /// Puts [songId] right after the current song and marks it "added by you"; a song already in
  /// the queue is moved there (spec §6.10). Throws [SongIsPlayingException] for the song that
  /// plays now. Returns the undo, which does nothing when the queue changed since in a way that
  /// makes it unsafe (the user acted again, or the song already played).
  Future<Future<void> Function()> playNext(int songId) async {
    final playerState = await player.getState();
    if (playerState.currentSongId == songId) {
      throw const SongIsPlayingException();
    }
    final target = playerState.hasQueue ? playerState.currentIndex + 1 : 0;
    final queue = playerState.queueSongIds;
    final existing = queue.indexOf(songId, target);
    final wasAdded = state.addedByYouSongIds.contains(songId);
    if (existing >= 0) {
      await player.moveItem(existing, target);
    } else {
      final songs = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
      if (songs.isEmpty) {
        throw StateError('Song $songId is not in the library.');
      }
      await player.insertNext([queueItemForSong(songs.single)]);
    }
    state = state.copyWith(addedByYouSongIds: {...state.addedByYouSongIds, songId});
    final forget = addedMeanwhile.addNext({songId});
    return () async {
      final now = await player.getState();
      // The song already moved on or played: nothing safe to undo.
      if (target >= now.queueSongIds.length || now.queueSongIds[target] != songId) {
        return;
      }
      if (existing >= 0) {
        await player.moveItem(target, existing);
      } else {
        await player.removeItem(target);
      }
      forget();
      if (!wasAdded) {
        state = state.copyWith(addedByYouSongIds: {...state.addedByYouSongIds}..remove(songId));
      }
    };
  }

  /// Puts [songIds] right after the current song, in order, as "added by you" (More like this ›
  /// "Play these next", Play next of several songs). Songs already in the queue after the
  /// current one are moved. The current song is skipped. One queue change for the whole list,
  /// like [playNext] for each; with no queue they become the queue, the first one current.
  /// Returns the undo, or null when there was nothing to add (only the current song).
  Future<Future<void> Function()?> playAllNext(List<int> songIds) async {
    final playerState = await player.getState();
    final added = {...songIds}..remove(playerState.currentSongId);
    if (added.isEmpty) return null;
    final firstIndex = playerState.hasQueue ? playerState.currentIndex + 1 : 0;
    final upcoming = playerState.queueSongIds.sublist(firstIndex);
    final target = [
      ...added,
      for (final id in upcoming)
        if (!added.contains(id)) id,
    ];
    final songs = await ref.read(libraryRepositoryProvider).songsByIds({...target});
    final missing = added.difference({for (final song in songs) song.id});
    if (missing.isNotEmpty) {
      throw StateError('Songs $missing are not in the library.');
    }
    final addedBefore = state.addedByYouSongIds;
    await player.replaceUpcoming(firstIndex, queueItemsInOrder(target, songs));
    state = state.copyWith(addedByYouSongIds: {...state.addedByYouSongIds, ...added});
    final forget = addedMeanwhile.addNext(added);
    return _undoUpcoming(
      wasEmpty: !playerState.hasQueue,
      fromIndex: firstIndex,
      before: upcoming,
      after: target,
      newlyAdded: added.difference(addedBefore),
      forget: forget,
    );
  }

  /// Puts [songIds] last in the queue, in order, in one change (Add to end of queue of several
  /// songs). The current song is skipped. Returns the undo, or null when there was nothing to
  /// add (only the current song).
  Future<Future<void> Function()?> addAllToEnd(List<int> songIds) async {
    final playerState = await player.getState();
    final added = [
      for (final id in {...songIds})
        if (id != playerState.currentSongId) id,
    ];
    if (added.isEmpty) return null;
    final songs = await ref.read(libraryRepositoryProvider).songsByIds(added);
    final missing = added.toSet().difference({for (final song in songs) song.id});
    if (missing.isNotEmpty) {
      throw StateError('Songs $missing are not in the library.');
    }
    await player.append(queueItemsInOrder(added, songs));
    final endBefore = state.addedToEndSongIds;
    state = state.copyWith(addedToEndSongIds: {...endBefore, ...added});
    final forget = addedMeanwhile.addToEnd(added);
    return _undoUpcoming(
      wasEmpty: !playerState.hasQueue,
      fromIndex: playerState.queueSongIds.length,
      before: const [],
      after: added,
      newlyAdded: const {},
      newlyAddedToEnd: added.toSet().difference(endBefore),
      forget: forget,
    );
  }

  /// Puts the songs from [fromIndex] on back to [before] (they are [after] now) and takes
  /// [newlyAdded] out of "added by you"; [forget] takes them out of [addedMeanwhile]. Does
  /// nothing when the queue changed since in a way that makes it unsafe (the user acted again, or
  /// playback moved into the changed part). A queue that was empty is cleared again.
  Future<void> Function() _undoUpcoming({
    required bool wasEmpty,
    required int fromIndex,
    required List<int> before,
    required List<int> after,
    required Set<int> newlyAdded,
    required void Function() forget,
    Set<int> newlyAddedToEnd = const {},
  }) => () async {
    final now = await player.getState();
    final queue = now.queueSongIds;
    if (wasEmpty) {
      if (!listEquals(queue, after)) return;
      await player.setQueue(const []);
    } else {
      if (!now.hasQueue ||
          now.currentIndex >= fromIndex ||
          queue.length < fromIndex ||
          !listEquals(queue.sublist(fromIndex), after)) {
        return;
      }
      final songs = await ref.read(libraryRepositoryProvider).songsByIds(before.toSet());
      await player.replaceUpcoming(fromIndex, queueItemsInOrder(before, songs));
    }
    forget();
    if (newlyAdded.isNotEmpty) {
      state = state.copyWith(
        addedByYouSongIds: {...state.addedByYouSongIds}..removeAll(newlyAdded),
      );
    }
    if (newlyAddedToEnd.isNotEmpty) {
      state = state.copyWith(
        addedToEndSongIds: {...state.addedToEndSongIds}..removeAll(newlyAddedToEnd),
      );
    }
  };

  /// Puts [songId] last in the queue (spec §6.10). Returns its 1-based place and the undo.
  Future<(int place, Future<void> Function() undo)> addToEnd(int songId) async {
    final playerState = await player.getState();
    if (playerState.currentSongId == songId) {
      throw const SongIsPlayingException();
    }
    final songs = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
    if (songs.isEmpty) throw StateError('Song $songId is not in the library.');
    await player.append([queueItemForSong(songs.single)]);
    final index = playerState.queueSongIds.length;
    final wasMarked = state.addedToEndSongIds.contains(songId);
    state = state.copyWith(addedToEndSongIds: {...state.addedToEndSongIds, songId});
    final forget = addedMeanwhile.addToEnd({songId});
    return (
      index + 1,
      () async {
        final now = await player.getState();
        if (index < now.queueSongIds.length && now.queueSongIds[index] == songId) {
          await player.removeItem(index);
          forget();
          if (!wasMarked) {
            state = state.copyWith(addedToEndSongIds: {...state.addedToEndSongIds}..remove(songId));
          }
        }
      },
    );
  }

  /// Queue › Clear: takes the "added by you" songs after the current one out in one change.
  /// Returns how many went and the undo.
  Future<(int count, Future<void> Function() undo)> clearAddedByYou() async {
    final cleared = await clearAddedSongs(
      player,
      ref.read(libraryRepositoryProvider),
      state.addedByYouSongIds,
    );
    final songIds = cleared.songIds;
    if (songIds.isEmpty) return (0, () async {});
    final wereAddedToEnd = state.addedToEndSongIds.intersection(songIds);
    state = state.copyWith(
      addedByYouSongIds: state.addedByYouSongIds.difference(songIds),
      addedToEndSongIds: state.addedToEndSongIds.difference(songIds),
    );
    final putBack = addedMeanwhile.remove(songIds);
    return (
      songIds.length,
      () async {
        if (!await cleared.undo()) return;
        putBack();
        state = state.copyWith(
          addedByYouSongIds: {...state.addedByYouSongIds, ...songIds},
          addedToEndSongIds: {...state.addedToEndSongIds, ...wereAddedToEnd},
        );
      },
    );
  }

  /// Removes the song at [index] of the queue (not the current one). The undo puts it back at
  /// the same place.
  Future<Future<void> Function()> removeAt(int index) async {
    final playerState = await player.getState();
    RangeError.checkValidIndex(index, playerState.queueSongIds, 'index');
    if (index == playerState.currentIndex) throw const SongIsPlayingException();
    final songId = playerState.queueSongIds[index];
    final songs = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
    if (songs.isEmpty) throw StateError('Song $songId is not in the library.');
    final item = queueItemForSong(songs.single);
    final wasAdded = state.addedByYouSongIds.contains(songId);
    final wasAddedToEnd = state.addedToEndSongIds.contains(songId);
    await player.removeItem(index);
    final putBack = addedMeanwhile.remove({songId});
    if (wasAdded || wasAddedToEnd) {
      state = state.copyWith(
        addedByYouSongIds: wasAdded ? ({...state.addedByYouSongIds}..remove(songId)) : null,
        addedToEndSongIds: wasAddedToEnd ? ({...state.addedToEndSongIds}..remove(songId)) : null,
      );
    }
    return () async {
      await player.append([item]);
      final now = await player.getState();
      final last = now.queueSongIds.length - 1;
      final target = min(index, last);
      if (target != last) await player.moveItem(last, target);
      putBack();
      if (wasAdded || wasAddedToEnd) {
        state = state.copyWith(
          addedByYouSongIds: wasAdded ? {...state.addedByYouSongIds, songId} : null,
          addedToEndSongIds: wasAddedToEnd ? {...state.addedToEndSongIds, songId} : null,
        );
      }
    };
  }
}

/// The song the user tried to add is the one playing now ("This song is playing now").
class SongIsPlayingException implements Exception {
  const SongIsPlayingException();

  @override
  String toString() => 'SongIsPlayingException: the song is playing now';
}
