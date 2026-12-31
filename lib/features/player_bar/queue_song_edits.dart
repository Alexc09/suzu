import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/queue/song_copies.dart';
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

  /// Changes [queue] with [change] as the player changed it, and keeps which copies in it the user
  /// added.
  void _keepMarks(List<int> queue, void Function(List<QueuePlace> places) change) {
    final places = state.placesOf(queue);
    change(places);
    state = state.withPlaces(places);
  }

  static QueuePlace _placeOf(int songId, {bool isPlayNext = false, bool isAddedToEnd = false}) =>
      (songId: songId, isPlayNext: isPlayNext, isAddedToEnd: isAddedToEnd);

  static QueuePlace _asPlayNext(QueuePlace place) =>
      _placeOf(place.songId, isPlayNext: true, isAddedToEnd: place.isAddedToEnd);

  /// Puts [songId] right after the current song and marks it "added by you"; a song already in
  /// the queue is moved there (its nearest copy after the current song, spec §6.10). Throws [SongIsPlayingException] for the song that
  /// plays now. Returns the undo, which does nothing when the queue changed since in a way that
  /// makes it unsafe (the user acted again, or the song already played).
  Future<Future<void> Function()> playNext(int songId) => editQueue(() async {
    final playerState = await player.getState();
    if (playerState.currentSongId == songId) {
      throw const SongIsPlayingException();
    }
    var target = playerState.hasQueue ? playerState.currentIndex + 1 : 0;
    final queue = playerState.queueSongIds;
    final existing = queue.indexOf(songId, target);
    if (existing >= 0) {
      await player.moveItem(existing, target);
      target = await _afterCurrent(songId, target);
    } else {
      final songs = await playableSongs(ref.read(libraryRepositoryProvider), [songId]);
      if (songs.isEmpty) throw StateError('Song $songId is not on the phone.');
      await player.insertNext([queueItemForSong(songs.single)]);
    }
    final after = [...queue];
    if (existing >= 0) after.removeAt(existing);
    after.insert(target, songId);
    late final QueuePlace placeBefore;
    _keepMarks(queue, (places) {
      placeBefore = existing >= 0 ? places.removeAt(existing) : _placeOf(songId);
      places.insert(target, _asPlayNext(placeBefore));
    });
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
      _keepMarks(now.queueSongIds, (places) {
        places.removeAt(target);
        if (existing >= 0) places.insert(existing, placeBefore);
      });
    });
  });

  /// [songId] was moved to [place], right after the song that played when the queue was read. When
  /// the next song has begun meanwhile, it stands before that one: it moves on. Returns its place.
  Future<int> _afterCurrent(int songId, int place) async {
    final now = await player.getState();
    final isPassed = now.currentIndex > place && now.queueSongIds.elementAtOrNull(place) == songId;
    if (!isPassed) return place;
    // Taking it out moves the current song one place back, so this is right after it.
    await player.moveItem(place, now.currentIndex);
    return now.currentIndex;
  }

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
    await player.replaceUpcoming(firstIndex, queueItemsInOrder(target, songs));
    late final List<QueuePlace> placesBefore;
    _keepMarks(playerState.queueSongIds, (places) {
      placesBefore = places.sublist(firstIndex);
      final others = [...placesBefore];
      final moved = [
        for (final id in added)
          switch (others.indexWhere((place) => place.songId == id)) {
            -1 => _placeOf(id, isPlayNext: true),
            final index => _asPlayNext(others.removeAt(index)),
          },
      ];
      places.replaceRange(firstIndex, places.length, [...moved, ...others]);
    });
    final forget = addedMeanwhile.addNext(added);
    return _undoUpcoming(
      wasEmpty: !playerState.hasQueue,
      fromIndex: firstIndex,
      before: placesBefore,
      after: target,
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
    _keepMarks(
      playerState.queueSongIds,
      (places) => places.addAll([for (final id in added) _placeOf(id, isAddedToEnd: true)]),
    );
    final forget = addedMeanwhile.addToEnd(added);
    return _undoUpcoming(
      wasEmpty: !playerState.hasQueue,
      fromIndex: playerState.queueSongIds.length,
      before: const [],
      after: added,
      forget: forget,
    );
  });

  /// Puts the songs from [fromIndex] on back to [before] (they are [after] now), with the marks they
  /// had; [forget] takes the ones added out of [addedMeanwhile]. Does
  /// nothing when the queue changed since in a way that makes it unsafe (the user acted again, or
  /// playback moved into the changed part). A queue that was empty is cleared again.
  Future<void> Function() _undoUpcoming({
    required bool wasEmpty,
    required int fromIndex,
    required List<QueuePlace> before,
    required List<int> after,
    required void Function() forget,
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
          final songIds = [for (final place in before) place.songId];
          final songs = await ref.read(libraryRepositoryProvider).songsByIds(songIds.toSet());
          await player.replaceUpcoming(fromIndex, queueItemsInOrder(songIds, songs));
        }
        forget();
        _keepMarks(
          queue,
          (places) => places.replaceRange(wasEmpty ? 0 : fromIndex, places.length, before),
        );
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
    _keepMarks(
      playerState.queueSongIds,
      (places) => places.add(_placeOf(songId, isAddedToEnd: true)),
    );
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
        _keepMarks(now.queueSongIds, (places) => places.removeAt(index));
      }),
    );
  });

  /// Queue › Clear: takes the "added by you" songs after the current one out in one change.
  /// Returns how many went and the undo.
  Future<(int count, Future<void> Function() undo)> clearAddedByYou() => editQueue(() async {
    final cleared = await clearAddedSongs(
      player,
      ref.read(libraryRepositoryProvider),
      state.playNextCopies,
    );
    final songIds = cleared.songIds;
    if (songIds.isEmpty) return (0, () async {});
    final to = cleared.from + songIds.length;
    late final List<QueuePlace> clearedPlaces;
    late final List<int> left;
    _keepMarks(cleared.queue, (places) {
      clearedPlaces = places.sublist(cleared.from, to);
      places.removeRange(cleared.from, to);
      left = [for (final place in places) place.songId];
    });
    final putBack = addedMeanwhile.remove(songIds.toSet());
    return (
      songIds.length,
      () => editQueue(() async {
        final index = await cleared.undo();
        if (index == null) return;
        putBack();
        _keepMarks(left, (places) => places.insertAll(index, clearedPlaces));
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
    await player.removeItem(index);
    final left = [...queue]..removeAt(index);
    final putBack = addedMeanwhile.remove({songId});
    late final QueuePlace removed;
    _keepMarks(queue, (places) => removed = places.removeAt(index));
    return () => editQueue(() async {
      if (!listEquals((await player.getState()).queueSongIds, left)) return;
      await player.replaceRange(index, index, [item]);
      putBack();
      _keepMarks(left, (places) => places.insert(index, removed));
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
    if (to == from) return;
    await player.moveItem(from, to);
    _keepMarks(playerState.queueSongIds, (places) => places.insert(to, places.removeAt(from)));
  });

  /// Goes back from the first song of the queue to [songId], heard before it: that song now stands
  /// before it, so the queue plays on from there. One that still comes in the queue is moved, as in
  /// [playNext]. Does nothing when another place of the queue plays by now, or the song is gone.
  Future<void> playBeforeFirst(int songId) => editQueue(() async {
    final playerState = await player.getState();
    final queue = playerState.queueSongIds;
    if (queue.isEmpty || playerState.currentIndex != 0 || queue.first == songId) return;
    final existing = queue.indexOf(songId);
    if (existing > 0) {
      await player.moveItem(existing, 0);
    } else {
      final songs = await playableSongs(ref.read(libraryRepositoryProvider), [songId]);
      if (songs.isEmpty) return;
      await player.replaceRange(0, 0, [queueItemForSong(songs.single)]);
    }
    _keepMarks(
      queue,
      (places) => places.insert(0, existing > 0 ? places.removeAt(existing) : _placeOf(songId)),
    );
    await player.skipToIndex(0);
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
