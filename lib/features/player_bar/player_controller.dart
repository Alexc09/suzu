import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart' show Song;
import '../../data/logic/smart_shuffle.dart';
import '../../data/logic/song_grouping.dart';
import '../../data/providers.dart';
import '../../platform/models.dart';
import '../../platform/player_service.dart';
import '../../platform/providers.dart';
import 'playback_session.dart';
import 'song_queue_items.dart';

export 'playback_session.dart' show PlaybackSession, addedByYouRunLength;

/// The random source for smart shuffle. Tests fix it.
final playerRandomProvider = Provider<Random>((ref) => Random());

/// Plays lists of songs and keeps the [PlaybackSession]. Every screen that starts music goes
/// through this, so "Playing from", smart shuffle and "Added by you" stay right.
class PlayerController extends Notifier<PlaybackSession> {
  PlayerService get _player => ref.read(playerServiceProvider);

  @override
  PlaybackSession build() {
    final subscription = ref
        .read(playerServiceProvider)
        .states
        .listen(_onPlayerState);
    ref.onDispose(subscription.cancel);
    return const PlaybackSession();
  }

  /// A song that starts playing is no longer "added by you": it left the group.
  void _onPlayerState(PlayerState playerState) {
    final current = playerState.currentSongId;
    if (current != null && state.addedByYouSongIds.contains(current)) {
      state = state.copyWith(
        addedByYouSongIds: {...state.addedByYouSongIds}..remove(current),
      );
    }
  }

  /// Replaces the queue with [songIds] and plays from [startIndex]. With [shuffle], the songs
  /// are smart-shuffled and play from the first one of the new order (spec §6.11). Playing a
  /// new list clears the "added" marks.
  Future<void> playSongs(
    List<int> songIds, {
    required String listName,
    int startIndex = 0,
    bool shuffle = false,
  }) async {
    if (songIds.isEmpty) throw ArgumentError('There are no songs to play.');
    RangeError.checkValidIndex(startIndex, songIds, 'startIndex');
    final songs = songsInOrder(
      songIds,
      await ref.read(libraryRepositoryProvider).songsByIds(songIds.toSet()),
    );
    if (songs.isEmpty) {
      throw StateError(
        'None of the ${songIds.length} songs are in the library.',
      );
    }
    final startSongId = songIds[startIndex];
    final order = shuffle
        ? smartShuffle(
            [for (final song in songs) song.id],
            {
              for (final song in songs)
                song.id: SongGrouping(artist: song.artist, album: song.album),
            },
            ref.read(playerRandomProvider),
          )
        : [for (final song in songs) song.id];
    final songById = {for (final song in songs) song.id: song};
    final start = shuffle ? 0 : max(0, order.indexOf(startSongId));
    await _player.setQueue([
      for (final id in order) queueItemForSong(songById[id]!),
    ], startIndex: start);
    state = PlaybackSession(
      listName: listName,
      isShuffleOn: shuffle,
      listSongIds: [for (final song in songs) song.id],
    );
  }

  /// Turns smart shuffle on or off for the songs after the current one and the "Added by you"
  /// group. Off puts them back in the list's own order; songs the user added stay (spec §6.11).
  Future<void> setShuffle(bool isOn) async {
    if (isOn == state.isShuffleOn) return;
    final playerState = await _player.getState();
    final firstIndex = playerState.currentIndex + 1 + _addedRun(playerState);
    final upcoming = playerState.queueSongIds.sublist(
      min(firstIndex, playerState.queueSongIds.length),
    );
    final songs = await ref
        .read(libraryRepositoryProvider)
        .songsByIds(upcoming.toSet());
    final target = isOn ? _shuffled(upcoming, songs) : _inListOrder(upcoming);
    if (!listEquals(target, upcoming)) {
      await _player.replaceUpcoming(firstIndex, _queueItems(target, songs));
    }
    state = state.copyWith(isShuffleOn: isOn);
  }

  List<int> _shuffled(List<int> songIds, List<Song> songs) =>
      smartShuffle(songIds, {
        for (final song in songs)
          song.id: SongGrouping(artist: song.artist, album: song.album),
      }, ref.read(playerRandomProvider));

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
      return positionA != positionB
          ? positionA.compareTo(positionB)
          : a.$1.compareTo(b.$1);
    });
    return [for (final (_, id) in indexed) id];
  }

  int _addedRun(PlayerState playerState) => addedByYouRunLength(
    queueSongIds: playerState.queueSongIds,
    currentIndex: playerState.currentIndex,
    addedByYouSongIds: state.addedByYouSongIds,
  );

  /// Fills the queue after the current song with every other library song, smart-shuffled
  /// (Queue › "Turn on smart shuffle", spec §4.17), and plays from [listName]. With nothing
  /// playing, plays the whole library shuffled.
  Future<void> shuffleWholeLibrary({required String listName}) async {
    final library = await ref
        .read(libraryRepositoryProvider)
        .watchPresentSongs()
        .first;
    final playerState = await _player.getState();
    final current = playerState.currentSongId;
    if (!playerState.hasQueue || current == null) {
      if (library.isEmpty) return;
      await playSongs(
        [for (final song in library) song.id],
        listName: listName,
        shuffle: true,
      );
      return;
    }
    final others = [
      for (final song in library)
        if (song.id != current) song,
    ];
    final order = _shuffled([for (final song in others) song.id], others);
    // Songs after the current one are replaced; the songs already played stay as history.
    await _player.replaceUpcoming(
      playerState.currentIndex + 1,
      _queueItems(order, others),
    );
    state = PlaybackSession(
      listName: listName,
      isShuffleOn: true,
      listSongIds: [current, ...order],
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
      final songs = await ref.read(libraryRepositoryProvider).songsByIds([
        songId,
      ]);
      if (songs.isEmpty) {
        throw StateError('Song $songId is not in the library.');
      }
      await _player.insertNext([queueItemForSong(songs.single)]);
    }
    state = state.copyWith(
      addedByYouSongIds: {...state.addedByYouSongIds, songId},
    );
    return () async {
      final now = await _player.getState();
      // The song already moved on or played: nothing safe to undo.
      if (target >= now.queueSongIds.length ||
          now.queueSongIds[target] != songId) {
        return;
      }
      if (existing >= 0) {
        await _player.moveItem(target, existing);
      } else {
        await _player.removeItem(target);
      }
      if (!wasAdded) {
        state = state.copyWith(
          addedByYouSongIds: {...state.addedByYouSongIds}..remove(songId),
        );
      }
    };
  }

  /// Puts [songIds] right after the current song, in order, as "added by you" (More like this ›
  /// "Play these next"). Songs already in the queue after the current one are moved. The
  /// current song is skipped. One queue change for the whole list, like [playNext] for each.
  Future<void> playAllNext(List<int> songIds) async {
    final playerState = await _player.getState();
    final added = {...songIds}..remove(playerState.currentSongId);
    if (added.isEmpty) return;
    final firstIndex = playerState.hasQueue ? playerState.currentIndex + 1 : 0;
    final upcoming = playerState.queueSongIds.sublist(firstIndex);
    final target = [
      ...added,
      for (final id in upcoming)
        if (!added.contains(id)) id,
    ];
    final songs = await ref.read(libraryRepositoryProvider).songsByIds({
      ...target,
    });
    final missing = added.difference({for (final song in songs) song.id});
    if (missing.isNotEmpty) {
      throw StateError('Songs $missing are not in the library.');
    }
    await _player.replaceUpcoming(firstIndex, _queueItems(target, songs));
    state = state.copyWith(
      addedByYouSongIds: {...state.addedByYouSongIds, ...added},
    );
  }

  /// Puts [songId] last in the queue (spec §6.10). Returns its 1-based place and the undo.
  Future<(int place, Future<void> Function() undo)> addToEnd(int songId) async {
    final playerState = await _player.getState();
    if (playerState.currentSongId == songId) {
      throw const SongIsPlayingException();
    }
    final songs = await ref.read(libraryRepositoryProvider).songsByIds([
      songId,
    ]);
    if (songs.isEmpty) throw StateError('Song $songId is not in the library.');
    await _player.append([queueItemForSong(songs.single)]);
    final index = playerState.queueSongIds.length;
    return (
      index + 1,
      () async {
        final now = await _player.getState();
        if (index < now.queueSongIds.length &&
            now.queueSongIds[index] == songId) {
          await _player.removeItem(index);
        }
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
    final songs = await ref.read(libraryRepositoryProvider).songsByIds([
      songId,
    ]);
    if (songs.isEmpty) throw StateError('Song $songId is not in the library.');
    final item = queueItemForSong(songs.single);
    final wasAdded = state.addedByYouSongIds.contains(songId);
    await _player.removeItem(index);
    if (wasAdded) {
      state = state.copyWith(
        addedByYouSongIds: {...state.addedByYouSongIds}..remove(songId),
      );
    }
    return () async {
      await _player.append([item]);
      final now = await _player.getState();
      final last = now.queueSongIds.length - 1;
      final target = min(index, last);
      if (target != last) await _player.moveItem(last, target);
      if (wasAdded) {
        state = state.copyWith(
          addedByYouSongIds: {...state.addedByYouSongIds, songId},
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

final playerControllerProvider =
    NotifierProvider<PlayerController, PlaybackSession>(PlayerController.new);
