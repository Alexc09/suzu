import 'package:flutter/foundation.dart';

import '../../data/repositories/library_repository.dart';
import '../../platform/player_service.dart';
import 'song_queue_items.dart';

/// What [clearAddedSongs] took out. [undo] returns false when the queue has another order or other
/// songs by now, and then changes nothing.
typedef ClearedSongs = ({Set<int> songIds, Future<bool> Function() undo});

/// Queue › Clear: takes the songs of [addedSongIds] that stand right after the current one out of
/// the queue in one change, and its undo puts them back in one change. One command each, because
/// every queue command re-posts the notification and sends the whole state back.
Future<ClearedSongs> clearAddedSongs(
  PlayerService player,
  LibraryRepository library,
  Set<int> addedSongIds,
) async {
  final before = await player.getState();
  final queue = before.queueSongIds;
  final from = before.currentIndex + 1;
  var to = from;
  if (before.hasQueue) {
    while (to < queue.length && addedSongIds.contains(queue[to])) {
      to++;
    }
  }
  if (to == from) return (songIds: const <int>{}, undo: () async => false);
  final removed = queue.sublist(from, to);
  final left = [...queue.take(from), ...queue.skip(to)];
  final rows = await library.songsByIds(removed.toSet());
  await player.replaceRange(from, to, const []);
  return (
    songIds: removed.toSet(),
    undo: () async {
      final now = await player.getState();
      if (!listEquals(now.queueSongIds, left)) return false;
      // Another song may play by now: they come after it.
      final index = now.currentIndex < from ? from : now.currentIndex + 1;
      await player.replaceRange(index, index, [
        for (final song in songsInOrder(removed, rows)) queueItemForSong(song),
      ]);
      return true;
    },
  );
}
