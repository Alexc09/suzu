import 'package:flutter/foundation.dart';

import 'queue_view_model.dart';

/// A song the user dropped in its group and the player has not moved yet. The page already shows it
/// in its new place, in the queue as it is now: songs may start or go meanwhile.
@immutable
class DroppedSong {
  const DroppedSong(this.entry, {required this.above, required this.below});

  final QueueEntry entry;

  /// The songs above and below it, as the user saw them when the drag began.
  final List<QueueEntry> above;
  final List<QueueEntry> below;

  /// [entries] with the song where the player's move will put it: right after the nearest song
  /// above it that is still there, or else right before the nearest one below it.
  List<QueueEntry> placedIn(List<QueueEntry> entries) {
    final from = _placeOf(entry, entries);
    if (from == null) return entries;
    final before = above.reversed.map((other) => _placeOf(other, entries)).nonNulls.firstOrNull;
    final after = below.map((other) => _placeOf(other, entries)).nonNulls.firstOrNull;
    final int to;
    if (before != null) {
      to = before < from ? before + 1 : before;
    } else if (after != null) {
      to = after > from ? after - 1 : after;
    } else {
      return entries;
    }
    // A moved song has a new place in the queue; what is nearest to its old one can be another copy.
    final isAtOldPlace = entries[from].queueIndex == entry.queueIndex;
    if (!isAtOldPlace && entries[to].song.id == entry.song.id) return entries;
    return [...entries]
      ..removeAt(from)
      ..insert(to, entries[from]);
  }

  /// Where [shown] is in [entries] now; of several copies of a song, the nearest to its old place.
  static int? _placeOf(QueueEntry shown, List<QueueEntry> entries) {
    int distanceOf(int index) => (entries[index].queueIndex - shown.queueIndex).abs();
    int? nearest;
    for (var i = 0; i < entries.length; i++) {
      if (entries[i].song.id != shown.song.id) continue;
      if (nearest == null || distanceOf(i) < distanceOf(nearest)) nearest = i;
    }
    return nearest;
  }
}
