import 'package:flutter/foundation.dart';

import '../../core/queue/song_copies.dart';
import '../../data/repositories/library_repository.dart';
import '../../platform/player_service.dart';
import 'song_queue_items.dart';

/// What [clearAddedSongs] took out: [songIds], which stood from place [from] on in [queue]. [undo]
/// returns the place it put them back at; null when the queue has another order or other songs by
/// now, and then changes nothing.
typedef ClearedSongs = ({
  List<int> queue,
  int from,
  List<int> songIds,
  Future<int?> Function() undo,
});

/// Queue › Clear: takes the songs of [playNextCopies] that stand right after the current one
/// out of the queue in one change, and its undo puts them back in one change. One command each, because
/// every queue command re-posts the notification and sends the whole state back.
Future<ClearedSongs> clearAddedSongs(
  PlayerService player,
  LibraryRepository library,
  Set<SongCopy> playNextCopies,
) async {
  final before = await player.getState();
  final queue = before.queueSongIds;
  final from = before.currentIndex + 1;
  final count = before.hasQueue
      ? addedByYouRunLength(
          queueSongIds: queue,
          currentIndex: before.currentIndex,
          playNextCopies: playNextCopies,
        )
      : 0;
  if (count == 0) return (queue: queue, from: from, songIds: const <int>[], undo: () async => null);
  final to = from + count;
  final removed = queue.sublist(from, to);
  final left = [...queue.take(from), ...queue.skip(to)];
  final rows = await library.songsByIds(removed.toSet());
  await player.replaceRange(from, to, const []);
  return (
    queue: queue,
    from: from,
    songIds: removed,
    undo: () async {
      final now = await player.getState();
      if (!listEquals(now.queueSongIds, left)) return null;
      // Another song may play by now: they come after it.
      final index = now.currentIndex < from ? from : now.currentIndex + 1;
      await player.replaceRange(index, index, [
        for (final song in songsInOrder(removed, rows)) queueItemForSong(song),
      ]);
      return index;
    },
  );
}
