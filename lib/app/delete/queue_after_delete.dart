/// How the player's queue changes when songs are deleted, and how Undo puts it back. Pure, so
/// it is unit tested without a player. Every change is one bridge call per side of the current
/// song (docs: never a loop of single removes).
library;

/// One queue command. [QueueReplaceRange] never holds the current song, so it keeps playing.
sealed class QueueEdit {
  const QueueEdit();
}

/// Replace the whole queue and play [startIndex] from its start (the current song was deleted).
/// An empty [songIds] clears the queue and stops.
final class QueueSetAll extends QueueEdit {
  const QueueSetAll(this.songIds, {required this.startIndex, required this.playWhenReady});
  final List<int> songIds;
  final int startIndex;
  final bool playWhenReady;
}

/// Replace the songs from [fromIndex] up to (not including) [toIndex].
final class QueueReplaceRange extends QueueEdit {
  const QueueReplaceRange(this.fromIndex, this.toIndex, this.songIds);
  final int fromIndex;
  final int toIndex;
  final List<int> songIds;
}

/// The queue before a delete, kept for Undo.
class QueueBeforeDelete {
  const QueueBeforeDelete({
    required this.songIds,
    required this.currentIndex,
    required this.isPlaying,
    required this.deletedSongIds,
    this.isRepeatAll = false,
  });

  final List<int> songIds;
  final int currentIndex;
  final bool isPlaying;

  /// Repeat all was on: a queue that runs out starts again from its first song and plays on.
  final bool isRepeatAll;
  final Set<int> deletedSongIds;

  /// Indexes of the songs that stay, in order.
  List<int> get keptIndexes => [
    for (var i = 0; i < songIds.length; i++)
      if (!deletedSongIds.contains(songIds[i])) i,
  ];

  /// The queue after the delete, as the player should then hold it.
  List<int> get keptSongIds => [for (final i in keptIndexes) songIds[i]];

  bool get touchesQueue => songIds.any(deletedSongIds.contains);
}

/// The commands that drop the deleted songs from the queue. When the current song goes, what
/// plays is what would play had it ended (design §2 "Player ⋮"): the next song that stays,
/// keeping play or pause. With none after it the queue goes back to its first song, paused as
/// when a queue runs out, or still playing with Repeat all. With no song left the queue is
/// cleared.
List<QueueEdit> queueEditsForDelete(QueueBeforeDelete before) {
  if (!before.touchesQueue) return const [];
  final current = before.currentIndex;
  final ids = before.songIds;
  if (before.deletedSongIds.contains(ids[current])) {
    final kept = before.keptIndexes;
    if (kept.isEmpty) {
      return const [QueueSetAll([], startIndex: 0, playWhenReady: false)];
    }
    // The next kept song after the current one, else the first kept song.
    final next = kept.indexWhere((i) => i > current);
    final ranOut = next < 0;
    return [
      QueueSetAll(
        before.keptSongIds,
        startIndex: ranOut ? 0 : next,
        playWhenReady: before.isPlaying && (!ranOut || before.isRepeatAll),
      ),
    ];
  }
  bool kept(int id) => !before.deletedSongIds.contains(id);
  final after = ids.sublist(current + 1);
  final earlier = ids.sublist(0, current);
  return [
    // The songs after the current one first, so the earlier indexes stay right.
    if (!after.every(kept)) QueueReplaceRange(current + 1, ids.length, after.where(kept).toList()),
    if (!earlier.every(kept)) QueueReplaceRange(0, current, earlier.where(kept).toList()),
  ];
}

/// The commands that put the deleted songs back where they were, with [nowSongIds] and
/// [nowCurrentIndex] the queue now. Playback stays on the song playing now. Returns nothing
/// when the queue changed since the delete in another way (the user played something else),
/// because the old places no longer mean anything; the songs are back in the lists anyway.
List<QueueEdit> queueEditsForUndo(
  QueueBeforeDelete before, {
  required List<int> nowSongIds,
  required int nowCurrentIndex,
}) {
  if (!before.touchesQueue) return const [];
  final keptIndexes = before.keptIndexes;
  if (!_sameIds(nowSongIds, before.keptSongIds)) return const [];
  if (nowSongIds.isEmpty) {
    // Every queued song was deleted: put the queue back, paused on the old song.
    return [QueueSetAll(before.songIds, startIndex: before.currentIndex, playWhenReady: false)];
  }
  final original = keptIndexes[nowCurrentIndex];
  final ids = before.songIds;
  final nowAfter = nowSongIds.length - nowCurrentIndex - 1;
  return [
    if (ids.length - original - 1 != nowAfter)
      QueueReplaceRange(nowCurrentIndex + 1, nowSongIds.length, ids.sublist(original + 1)),
    if (original != nowCurrentIndex)
      QueueReplaceRange(0, nowCurrentIndex, ids.sublist(0, original)),
  ];
}

bool _sameIds(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
