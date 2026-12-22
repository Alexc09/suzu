import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show debugPrint, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart' show Song;
import '../../core/shuffle/list_source.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../data/logic/shuffle_orders.dart';
import '../../data/providers.dart';
import '../../data/settings/playback_session_store.dart';
import '../../data/settings/settings_providers.dart';
import '../../platform/models.dart';
import '../../platform/player_service.dart';
import '../../platform/providers.dart';
import 'playback_session.dart';
import 'clear_added_songs.dart';
import 'song_queue_items.dart';

export 'playback_session.dart' show PlaybackSession, addedByYouRunLength;

/// The random source for shuffle. Tests fix it.
final playerRandomProvider = Provider<Random>((ref) => Random());

/// Plays lists of songs and keeps the [PlaybackSession]. Every screen that starts music goes
/// through this, so "Playing from", shuffle and "Added by you" stay right.
class PlayerController extends Notifier<PlaybackSession> {
  PlayerService get _player => ref.read(playerServiceProvider);

  @override
  PlaybackSession build() {
    final subscription = ref.read(playerServiceProvider).states.listen(_onPlayerState);
    ref.onDispose(subscription.cancel);
    listenSelf(_save);
    unawaited(
      _restoreSaved().catchError(
        // Without it "Playing from" stays empty until the next list plays; nothing else breaks.
        (Object error) => debugPrint('Could not restore the playback session: $error'),
      ),
    );
    return const PlaybackSession();
  }

  PlaybackSessionStore get _store => ref.read(playbackSessionStoreProvider);

  /// Saves each new session, so "Playing from", shuffle and "Added by you" come back with the
  /// queue after the app restarts (the queue lives on in the Kotlin playback service).
  void _save(PlaybackSession? previous, PlaybackSession next) {
    final listName = next.listName;
    if (listName == null || previous == next) return;
    _store
        .save(
          SavedPlaybackSession(
            listName: listName,
            shuffleKind: next.shuffleKind,
            isWholeLibrary: next.isWholeLibrary,
            listSongIds: next.listSongIds,
            addedByYouSongIds: next.addedByYouSongIds.toList(),
            addedToEndSongIds: next.addedToEndSongIds.toList(),
            source: next.source,
            listId: next.listId,
            listKey: next.listKey,
          ),
        )
        .catchError((Object error) => debugPrint('Could not save the playback session: $error'));
  }

  /// Puts back the saved session when the player still holds a queue from it, unless something
  /// was played meanwhile. After Android ended the app the player starts empty: the queue the
  /// playback service saved comes back first, paused, so the app shows what played last.
  Future<void> _restoreSaved() async {
    var playerState = await _player.getState();
    if (!ref.mounted) return;
    if (!playerState.hasQueue && await _player.restoreSavedQueue()) {
      if (!ref.mounted) return;
      playerState = await _player.getState();
    }
    final saved = await _store.read();
    if (saved == null || !ref.mounted) return;
    if (state.listName != null || !playerState.hasQueue) return;
    final savedSongIds = {
      ...saved.listSongIds,
      ...saved.addedByYouSongIds,
      ...saved.addedToEndSongIds,
    };
    // A queue with none of the saved songs came from elsewhere (for example the car).
    if (!playerState.queueSongIds.any(savedSongIds.contains)) return;
    state = PlaybackSession(
      listName: saved.listName,
      shuffleKind: saved.shuffleKind,
      isWholeLibrary: saved.isWholeLibrary,
      listSongIds: saved.listSongIds,
      addedByYouSongIds: saved.addedByYouSongIds.toSet(),
      addedToEndSongIds: saved.addedToEndSongIds.toSet(),
      source: saved.source,
      listId: saved.listId,
      listKey: saved.listKey,
    );
  }

  /// The playlist the session plays from is [listId] and is called [listName] now: it was renamed,
  /// or the session was saved before ids were kept. Does nothing when another list plays by now.
  void followPlaylist(ListSource source, {required int listId, required String listName}) {
    if (state.source != source || (state.listId ?? listId) != listId) return;
    state = state.copyWith(listId: listId, listName: listName);
  }

  /// A song that starts playing is no longer "added by you": it left the group.
  void _onPlayerState(PlayerState playerState) {
    final current = playerState.currentSongId;
    if (current == null) return;
    final leavesAddedGroup = state.addedByYouSongIds.contains(current);
    final leavesEndMarks = state.addedToEndSongIds.contains(current);
    if (!leavesAddedGroup && !leavesEndMarks) return;
    state = state.copyWith(
      addedByYouSongIds: leavesAddedGroup ? ({...state.addedByYouSongIds}..remove(current)) : null,
      addedToEndSongIds: leavesEndMarks ? ({...state.addedToEndSongIds}..remove(current)) : null,
    );
  }

  /// Replaces the queue with [songIds] and plays from [startIndex] (at [startPositionMs]), in list
  /// order. Playing a new list turns shuffle off and clears the "added" marks.
  Future<void> playSongs(
    List<int> songIds, {
    required String listName,
    int startIndex = 0,
    int startPositionMs = 0,
    ListSource source = ListSource.other,
    int? listId,
    String? listKey,
    int? openedFileId,
  }) async {
    if (songIds.isEmpty) throw ArgumentError('There are no songs to play.');
    RangeError.checkValidIndex(startIndex, songIds, 'startIndex');
    final songs = await _songsToPlay(songIds);
    final order = [for (final song in songs) song.id];
    await _player.setQueue(
      [for (final song in songs) queueItemForSong(song)],
      startIndex: max(0, order.indexOf(songIds[startIndex])),
      startPositionMs: startPositionMs,
      openedFileId: openedFileId,
    );
    state = PlaybackSession(
      listName: listName,
      listSongIds: order,
      source: source,
      listId: listId,
      listKey: listKey,
    );
  }

  /// Replaces the queue with [songIds] in a [kind] shuffled order and plays from its first song
  /// (spec §6.11), so every other song of the list follows. One bridge call for the whole list.
  /// [isWholeLibrary] says the list holds every song (kept for the Shuffle sheet's note).
  Future<void> playShuffled(
    List<int> songIds, {
    required String listName,
    required ShuffleKind kind,
    bool isWholeLibrary = false,
    ListSource source = ListSource.other,
    int? listId,
    String? listKey,
  }) async {
    final songs = await _songsToPlay(songIds);
    final listIds = [for (final song in songs) song.id];
    final order = await _shuffledOrder(listIds, kind);
    await _player.setQueue(_queueItems(order, songs));
    state = PlaybackSession(
      listName: listName,
      shuffleKind: kind,
      isWholeLibrary: isWholeLibrary,
      listSongIds: listIds,
      source: isWholeLibrary ? ListSource.library : source,
      listId: isWholeLibrary ? null : listId,
      listKey: isWholeLibrary ? null : listKey,
    );
  }

  /// The playback service replaced the queue by itself with every library song in random order
  /// (the widget's or Android Auto's Shuffle all). The player already plays it; this only brings
  /// the session in step: the list is the whole library (in the library's own order, so turning
  /// shuffle off puts that order back), shuffle is on (plain random), "Playing from" is
  /// [listName], and the "added" marks are gone.
  Future<void> adoptServiceShuffleAll({required String listName}) async {
    final library = await _librarySongs();
    if (!ref.mounted) return;
    state = PlaybackSession(
      listName: listName,
      shuffleKind: ShuffleKind.random,
      isWholeLibrary: true,
      listSongIds: [for (final song in library) song.id],
      source: ListSource.library,
    );
  }

  /// Plays every library song in a [kind] shuffled order, as [listName] (the whole library's
  /// name). Does nothing for an empty library.
  Future<void> playWholeLibraryShuffled({
    required String listName,
    required ShuffleKind kind,
  }) async {
    final library = await _librarySongs();
    if (library.isEmpty) return;
    await playShuffled(
      [for (final song in library) song.id],
      listName: listName,
      kind: kind,
      isWholeLibrary: true,
    );
  }

  /// The songs of [songIds] that are in the library, in order. Throws when none is.
  Future<List<Song>> _songsToPlay(List<int> songIds) async {
    if (songIds.isEmpty) throw ArgumentError('There are no songs to play.');
    final songs = songsInOrder(
      songIds,
      await ref.read(libraryRepositoryProvider).songsByIds(songIds.toSet()),
    );
    if (songs.isEmpty) {
      throw StateError('None of the ${songIds.length} songs are in the library.');
    }
    return songs;
  }

  Future<List<Song>> _librarySongs() =>
      ref.read(libraryRepositoryProvider).watchPresentSongs().first;

  /// Reorders the songs after the current one and the "Added by you" group with [kind] (Queue
  /// and Now playing › Shuffle). Off puts them back in the list's own order; songs the user
  /// added stay (spec §6.11). Picking a shuffle kind again shuffles again. One bridge call.
  ///
  /// The session shows [kind] at once, so every Shuffle button changes on the tap; the returned
  /// future ends when the queue is reordered. Quick changes reorder one after another, and one
  /// that a later change replaced before its turn is skipped. When the reorder fails, the
  /// session goes back to the kind before.
  Future<void> setShuffle(ShuffleKind kind) {
    if (kind == ShuffleKind.off && !state.isShuffleOn) return Future.value();
    final before = state.shuffleKind;
    state = state.copyWith(shuffleKind: kind);
    final earlier = _pendingReorder;
    // With none waiting it starts now, in the caller's zone, as any other queue change.
    final reorder = earlier == null
        ? _reorderForShuffle(kind, before)
        : earlier.then((_) => _reorderForShuffle(kind, before));
    late final Future<void> pending;
    pending = reorder.then((_) {}, onError: (Object _) {}).whenComplete(() {
      if (identical(_pendingReorder, pending)) _pendingReorder = null;
    });
    _pendingReorder = pending;
    return reorder;
  }

  /// The last reorder of [setShuffle] that has not ended; the next one waits for it.
  Future<void>? _pendingReorder;

  Future<void> _reorderForShuffle(ShuffleKind kind, ShuffleKind before) async {
    // A later change took its place: that one reorders.
    if (state.shuffleKind != kind) return;
    try {
      await _reorderUpcoming(kind);
    } catch (_) {
      if (ref.mounted && state.shuffleKind == kind) state = state.copyWith(shuffleKind: before);
      rethrow;
    }
  }

  Future<void> _reorderUpcoming(ShuffleKind kind) async {
    final playerState = await _player.getState();
    final firstIndex = min(
      playerState.currentIndex + 1 + _addedRun(playerState),
      playerState.queueSongIds.length,
    );
    final upcoming = playerState.queueSongIds.sublist(firstIndex);
    final songs = await ref.read(libraryRepositoryProvider).songsByIds(upcoming.toSet());
    final target = kind == ShuffleKind.off
        ? _inListOrder(upcoming)
        : await _shuffledOrder(
            upcoming,
            kind,
            // Similar to the song right before the reordered part.
            followsSongId: firstIndex > 0 ? playerState.queueSongIds[firstIndex - 1] : null,
          );
    if (!listEquals(target, upcoming)) {
      await _player.replaceUpcoming(firstIndex, _queueItems(target, songs));
    }
  }

  /// [songIds] in a [kind] shuffled order. "Shuffle by similarity" goes on from
  /// [followsSongId], the song before them, and runs in a background isolate.
  Future<List<int>> _shuffledOrder(
    List<int> songIds,
    ShuffleKind kind, {
    int? followsSongId,
  }) async {
    final random = ref.read(playerRandomProvider);
    switch (kind) {
      case ShuffleKind.off:
        throw ArgumentError.value(kind, 'kind', 'Off is not a shuffled order');
      case ShuffleKind.random:
        return randomOrder(songIds, random);
      case ShuffleKind.similarity:
        final tuning = ref.read(tuningProvider);
        return similarityOrderInBackground(
          matrix: await ref.read(soundRepositoryProvider).embeddingMatrix(),
          songIds: songIds,
          pickFromTop: tuning.queue.similarityShuffleTopCount,
          fitInPercent: tuning.queue.similarityShuffleFitInPercent,
          twinSimilarity: tuning.mixes.duplicateSimilarity,
          randomSeed: random.nextInt(_maxRandomSeed),
          followsSongId: followsSongId,
        );
    }
  }

  /// Seeds for the background shuffle stay below 2^31, which every platform's Random takes.
  static const int _maxRandomSeed = 1 << 31;

  /// One queue item per id, in order. A queued song whose row is gone from the database can't
  /// be rebuilt, so it is left out.
  List<QueueItem> _queueItems(List<int> songIds, List<Song> songs) => [
    for (final song in songsInOrder(songIds, songs)) queueItemForSong(song),
  ];

  /// Songs from the list in the list's order; songs from elsewhere keep their place after them.
  List<int> _inListOrder(List<int> songIds) {
    final listPosition = <int, int>{};
    for (var i = 0; i < state.listSongIds.length; i++) {
      listPosition.putIfAbsent(state.listSongIds[i], () => i);
    }
    final indexed = [for (var i = 0; i < songIds.length; i++) (i, songIds[i])];
    indexed.sort((a, b) {
      final positionA = listPosition[a.$2] ?? state.listSongIds.length + a.$1;
      final positionB = listPosition[b.$2] ?? state.listSongIds.length + b.$1;
      return positionA != positionB ? positionA.compareTo(positionB) : a.$1.compareTo(b.$1);
    });
    return [for (final (_, id) in indexed) id];
  }

  int _addedRun(PlayerState playerState) => addedByYouRunLength(
    queueSongIds: playerState.queueSongIds,
    currentIndex: playerState.currentIndex,
    addedByYouSongIds: state.addedByYouSongIds,
  );

  /// Fills the queue after the current song with every other library song in a [kind] shuffled
  /// order, and plays from [listName] (the whole library's name). With nothing playing, plays
  /// the whole library shuffled. Turning shuffle off later puts the songs in library order.
  Future<void> shuffleWholeLibrary({required String listName, required ShuffleKind kind}) async {
    final library = await _librarySongs();
    final playerState = await _player.getState();
    final current = playerState.currentSongId;
    if (!playerState.hasQueue || current == null) {
      await playWholeLibraryShuffled(listName: listName, kind: kind);
      return;
    }
    final others = [
      for (final song in library)
        if (song.id != current) song,
    ];
    final order = await _shuffledOrder(
      [for (final song in others) song.id],
      kind,
      followsSongId: current,
    );
    // Songs after the current one are replaced; the songs already played stay as history.
    await _player.replaceUpcoming(playerState.currentIndex + 1, _queueItems(order, others));
    state = PlaybackSession(
      listName: listName,
      shuffleKind: kind,
      isWholeLibrary: true,
      listSongIds: [for (final song in library) song.id],
      source: ListSource.library,
    );
  }

  /// Puts [songId] right after the current song and marks it "added by you"; a song already in
  /// the queue is moved there (spec §6.10). Throws [SongIsPlayingException] for the song that
  /// plays now. Returns the undo, which does nothing when the queue changed since in a way that
  /// makes it unsafe (the user acted again, or the song already played).
  Future<Future<void> Function()> playNext(int songId) async {
    final playerState = await _player.getState();
    if (playerState.currentSongId == songId) {
      throw const SongIsPlayingException();
    }
    final target = playerState.hasQueue ? playerState.currentIndex + 1 : 0;
    final queue = playerState.queueSongIds;
    final existing = queue.indexOf(songId, target);
    final wasAdded = state.addedByYouSongIds.contains(songId);
    if (existing >= 0) {
      await _player.moveItem(existing, target);
    } else {
      final songs = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
      if (songs.isEmpty) {
        throw StateError('Song $songId is not in the library.');
      }
      await _player.insertNext([queueItemForSong(songs.single)]);
    }
    state = state.copyWith(addedByYouSongIds: {...state.addedByYouSongIds, songId});
    return () async {
      final now = await _player.getState();
      // The song already moved on or played: nothing safe to undo.
      if (target >= now.queueSongIds.length || now.queueSongIds[target] != songId) {
        return;
      }
      if (existing >= 0) {
        await _player.moveItem(target, existing);
      } else {
        await _player.removeItem(target);
      }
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
    final playerState = await _player.getState();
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
    await _player.replaceUpcoming(firstIndex, _queueItems(target, songs));
    state = state.copyWith(addedByYouSongIds: {...state.addedByYouSongIds, ...added});
    return _undoUpcoming(
      wasEmpty: !playerState.hasQueue,
      fromIndex: firstIndex,
      before: upcoming,
      after: target,
      newlyAdded: added.difference(addedBefore),
    );
  }

  /// Puts [songIds] last in the queue, in order, in one change (Add to end of queue of several
  /// songs). The current song is skipped. Returns the undo, or null when there was nothing to
  /// add (only the current song).
  Future<Future<void> Function()?> addAllToEnd(List<int> songIds) async {
    final playerState = await _player.getState();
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
    await _player.append(_queueItems(added, songs));
    final endBefore = state.addedToEndSongIds;
    state = state.copyWith(addedToEndSongIds: {...endBefore, ...added});
    return _undoUpcoming(
      wasEmpty: !playerState.hasQueue,
      fromIndex: playerState.queueSongIds.length,
      before: const [],
      after: added,
      newlyAdded: const {},
      newlyAddedToEnd: added.toSet().difference(endBefore),
    );
  }

  /// Puts the songs from [fromIndex] on back to [before] (they are [after] now) and takes
  /// [newlyAdded] out of "added by you". Does nothing when the queue changed since in a way that
  /// makes it unsafe (the user acted again, or playback moved into the changed part). A queue
  /// that was empty is cleared again.
  Future<void> Function() _undoUpcoming({
    required bool wasEmpty,
    required int fromIndex,
    required List<int> before,
    required List<int> after,
    required Set<int> newlyAdded,
    Set<int> newlyAddedToEnd = const {},
  }) => () async {
    final now = await _player.getState();
    final queue = now.queueSongIds;
    if (wasEmpty) {
      if (!listEquals(queue, after)) return;
      await _player.setQueue(const []);
    } else {
      if (!now.hasQueue ||
          now.currentIndex >= fromIndex ||
          queue.length < fromIndex ||
          !listEquals(queue.sublist(fromIndex), after)) {
        return;
      }
      final songs = await ref.read(libraryRepositoryProvider).songsByIds(before.toSet());
      await _player.replaceUpcoming(fromIndex, _queueItems(before, songs));
    }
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
    final playerState = await _player.getState();
    if (playerState.currentSongId == songId) {
      throw const SongIsPlayingException();
    }
    final songs = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
    if (songs.isEmpty) throw StateError('Song $songId is not in the library.');
    await _player.append([queueItemForSong(songs.single)]);
    final index = playerState.queueSongIds.length;
    final wasMarked = state.addedToEndSongIds.contains(songId);
    state = state.copyWith(addedToEndSongIds: {...state.addedToEndSongIds, songId});
    return (
      index + 1,
      () async {
        final now = await _player.getState();
        if (index < now.queueSongIds.length && now.queueSongIds[index] == songId) {
          await _player.removeItem(index);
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
      _player,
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
    return (
      songIds.length,
      () async {
        if (!await cleared.undo()) return;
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
    final playerState = await _player.getState();
    RangeError.checkValidIndex(index, playerState.queueSongIds, 'index');
    if (index == playerState.currentIndex) throw const SongIsPlayingException();
    final songId = playerState.queueSongIds[index];
    final songs = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
    if (songs.isEmpty) throw StateError('Song $songId is not in the library.');
    final item = queueItemForSong(songs.single);
    final wasAdded = state.addedByYouSongIds.contains(songId);
    final wasAddedToEnd = state.addedToEndSongIds.contains(songId);
    await _player.removeItem(index);
    if (wasAdded || wasAddedToEnd) {
      state = state.copyWith(
        addedByYouSongIds: wasAdded ? ({...state.addedByYouSongIds}..remove(songId)) : null,
        addedToEndSongIds: wasAddedToEnd ? ({...state.addedToEndSongIds}..remove(songId)) : null,
      );
    }
    return () async {
      await _player.append([item]);
      final now = await _player.getState();
      final last = now.queueSongIds.length - 1;
      final target = min(index, last);
      if (target != last) await _player.moveItem(last, target);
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

final playerControllerProvider = NotifierProvider<PlayerController, PlaybackSession>(
  PlayerController.new,
);
