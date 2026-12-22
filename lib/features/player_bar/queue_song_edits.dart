import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../platform/models.dart';
import '../../platform/player_service.dart';
import 'clear_added_songs.dart';
import 'playback_session.dart';
import 'shuffle_work.dart';
import 'song_queue_items.dart';

/// Play next, Add to end of queue, Clear and Remove, each with its undo: the part of
/// `PlayerController` that changes single songs of the queue and their "added" marks.
mixin QueueSongEdits on Notifier<PlaybackSession> {
  PlayerService get player;

  /// What the user adds, for a list whose order is being worked out meanwhile.
  AddedMeanwhile get addedMeanwhile;

  /// Runs what reads the queue and then changes it, with no other edit in between.
  Future<T> editQueue<T>(Future<T> Function() edit);

  /// Puts [songId] right after the current song and marks it "added by you"; a song already in
  /// the queue is moved there (its nearest copy after the current song, spec §6.10). Throws [SongIsPlayingException] for the song that
  /// plays now. Returns the undo, which does nothing when the queue changed since in a way that
  /// makes it unsafe (the user acted again, or the song already played).
  Future<Future<void> Function()> playNext(int songId) => editQueue(() async {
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
      final songs = await playableSongs(ref.read(libraryRepositoryProvider), [songId]);
      if (songs.isEmpty) throw StateError('Song $songId is not on the phone.');
      await player.insertNext([queueItemForSong(songs.single)]);
    }
    final after = [...queue];
    if (existing >= 0) after.removeAt(existing);
    after.insert(target, songId);
    state = state.copyWith(addedByYouSongIds: {...state.addedByYouSongIds, songId});
    final forget = addedMeanwhile.addNext({songId});
    return () => editQueue(() async {
      final now = await player.getState();
      // The user acted again, or the song plays or played: nothing safe to undo.
      if (!_isUntouched(now, after, from: target, wasEmpty: !playerState.hasQueue)) return;
      if (existing >= 0) {
        await player.moveItem(target, existing);
      } else {
        await player.removeItem(target);
      }
      forget();
      if (!wasAdded) {
        state = state.copyWith(addedByYouSongIds: {...state.addedByYouSongIds}..remove(songId));
      }
    });
  });

  /// Whether the queue still starts with [after], as an edit left it (songs may have been added
  /// at its end), with playback not yet in the part [from] that place on. In a queue that was empty before, the first song added is current.
  static bool _isUntouched(
    PlayerState now,
    List<int> after, {
    required int from,
    required bool wasEmpty,
  }) =>
      (wasEmpty || now.currentIndex < from) &&
      listEquals(now.queueSongIds.take(after.length).toList(), after);

  /// Puts [songIds] right after the current song, in order, as "added by you" (More like this ›
  /// "Play these next", Play next of several songs). A song already in the queue after the
  /// current one is moved: its nearest copy, when it is there more than once. The current song is skipped. One queue change for the whole list,
  /// like [playNext] for each; with no queue they become the queue, the first one current.
  /// Songs that are gone from the phone are left out. Returns the undo, or null when there was
  /// nothing to add (only the current song or songs that are gone).
  Future<Future<void> Function()?> playAllNext(List<int> songIds) => editQueue(() async {
    final playerState = await player.getState();
    final playable = await _playableIds(songIds);
    final added = {
      for (final id in songIds)
        if (id != playerState.currentSongId && playable.contains(id)) id,
    };
    if (added.isEmpty) return null;
    final firstIndex = playerState.hasQueue ? playerState.currentIndex + 1 : 0;
    final upcoming = playerState.queueSongIds.sublist(firstIndex);
    // One copy of each moves, the nearest one; the others stay where they are.
    final others = [...upcoming];
    added.forEach(others.remove);
    final target = [...added, ...others];
    final songs = await ref.read(libraryRepositoryProvider).songsByIds({...target});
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
  });

  Future<Set<int>> _playableIds(Iterable<int> songIds) async => {
    for (final song in await playableSongs(ref.read(libraryRepositoryProvider), songIds.toSet()))
      song.id,
  };

  /// Puts [songIds] last in the queue, in order, in one change (Add to end of queue of several
  /// songs). The current song and songs that are gone are skipped. Returns the undo, or null when
  /// there was nothing to add.
  Future<Future<void> Function()?> addAllToEnd(List<int> songIds) => editQueue(() async {
    final playerState = await player.getState();
    final songs = await playableSongs(ref.read(libraryRepositoryProvider), songIds.toSet());
    final playable = {for (final song in songs) song.id};
    final added = [
      for (final id in {...songIds})
        if (id != playerState.currentSongId && playable.contains(id)) id,
    ];
    if (added.isEmpty) return null;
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
  });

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
  }) =>
      () => editQueue(() async {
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
      });

  /// Puts [songId] last in the queue (spec §6.10). Returns its 1-based place and the undo.
  Future<(int place, Future<void> Function() undo)> addToEnd(int songId) => editQueue(() async {
    final playerState = await player.getState();
    if (playerState.currentSongId == songId) {
      throw const SongIsPlayingException();
    }
    final songs = await playableSongs(ref.read(libraryRepositoryProvider), [songId]);
    if (songs.isEmpty) throw StateError('Song $songId is not on the phone.');
    await player.append([queueItemForSong(songs.single)]);
    final index = playerState.queueSongIds.length;
    final wasMarked = state.addedToEndSongIds.contains(songId);
    state = state.copyWith(addedToEndSongIds: {...state.addedToEndSongIds, songId});
    final forget = addedMeanwhile.addToEnd({songId});
    return (
      index + 1,
      () => editQueue(() async {
        final now = await player.getState();
        // As in [playNext].
        final after = [...playerState.queueSongIds, songId];
        if (!_isUntouched(now, after, from: index, wasEmpty: !playerState.hasQueue)) return;
        await player.removeItem(index);
        forget();
        if (!wasMarked) {
          state = state.copyWith(addedToEndSongIds: {...state.addedToEndSongIds}..remove(songId));
        }
      }),
    );
  });

  /// Queue › Clear: takes the "added by you" songs after the current one out in one change.
  /// Returns how many went and the undo.
  Future<(int count, Future<void> Function() undo)> clearAddedByYou() => editQueue(() async {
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
      () => editQueue(() async {
        if (!await cleared.undo()) return;
        putBack();
        state = state.copyWith(
          addedByYouSongIds: {...state.addedByYouSongIds, ...songIds},
          addedToEndSongIds: {...state.addedToEndSongIds, ...wereAddedToEnd},
        );
      }),
    );
  });

  /// Removes the song at [index] of the queue as it is now (not the current one), also when an
  /// edit that still runs gives it another place. The undo puts it back at the same place; it does
  /// nothing when the queue has other songs or another order by then.
  Future<Future<void> Function()> removeAt(int index) {
    final queueNow = player.state.queueSongIds;
    RangeError.checkValidIndex(index, queueNow, 'index');
    final songId = queueNow[index];
    return editQueue(() => _remove(songId, index));
  }

  Future<Future<void> Function()> _remove(int songId, int shownIndex) async {
    final playerState = await player.getState();
    final queue = playerState.queueSongIds;
    final index = _placeNearest(queue, songId, shownIndex);
    // Another edit took it out already.
    if (index < 0) return () async {};
    if (index == playerState.currentIndex) throw const SongIsPlayingException();
    final songs = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
    if (songs.isEmpty) throw StateError('Song $songId is not in the library.');
    final item = queueItemForSong(songs.single);
    final wasAdded = state.addedByYouSongIds.contains(songId);
    final wasAddedToEnd = state.addedToEndSongIds.contains(songId);
    await player.removeItem(index);
    final left = [...queue]..removeAt(index);
    final putBack = addedMeanwhile.remove({songId});
    if (wasAdded || wasAddedToEnd) {
      state = state.copyWith(
        addedByYouSongIds: wasAdded ? ({...state.addedByYouSongIds}..remove(songId)) : null,
        addedToEndSongIds: wasAddedToEnd ? ({...state.addedToEndSongIds}..remove(songId)) : null,
      );
    }
    return () => editQueue(() async {
      if (!listEquals((await player.getState()).queueSongIds, left)) return;
      await player.replaceRange(index, index, [item]);
      putBack();
      if (wasAdded || wasAddedToEnd) {
        state = state.copyWith(
          addedByYouSongIds: wasAdded ? {...state.addedByYouSongIds, songId} : null,
          addedToEndSongIds: wasAddedToEnd ? {...state.addedToEndSongIds, songId} : null,
        );
      }
    });
  }

  /// Moves [song] to right after the nearest song [above] it that still comes in the queue, or else
  /// right before the nearest one [below] it. The places are those the user saw when the drag
  /// began: the queue may have changed since. Does nothing when the song plays by now, played
  /// already or left the queue.
  Future<void> moveSong(
    ({int songId, int queueIndex}) song, {
    required List<({int songId, int queueIndex})> above,
    required List<({int songId, int queueIndex})> below,
  }) => editQueue(() async {
    final playerState = await player.getState();
    int? upcomingPlaceOf(({int songId, int queueIndex}) shown) {
      final index = _placeNearest(playerState.queueSongIds, shown.songId, shown.queueIndex);
      return index > playerState.currentIndex ? index : null;
    }

    final from = upcomingPlaceOf(song);
    if (from == null) return;
    // Counted without the song itself, which leaves its old place.
    int withoutSong(int index) => index > from ? index - 1 : index;
    final before = above.reversed.map(upcomingPlaceOf).nonNulls.firstOrNull;
    final after = before == null ? below.map(upcomingPlaceOf).nonNulls.firstOrNull : null;
    if (before == null && after == null) return;
    final to = before != null ? withoutSong(before) + 1 : withoutSong(after!);
    if (to != from) await player.moveItem(from, to);
  });

  /// The place of [songId] in [queue] that is nearest to [index]; -1 when it is not there. A song
  /// can be in the queue more than once.
  static int _placeNearest(List<int> queue, int songId, int index) {
    var nearest = -1;
    for (var i = 0; i < queue.length; i++) {
      if (queue[i] != songId) continue;
      if (nearest < 0 || (i - index).abs() < (nearest - index).abs()) nearest = i;
    }
    return nearest;
  }
}

/// The song the user tried to add is the one playing now ("This song is playing now").
class SongIsPlayingException implements Exception {
  const SongIsPlayingException();

  @override
  String toString() => 'SongIsPlayingException: the song is playing now';
}
