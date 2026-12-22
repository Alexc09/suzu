import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show immutable;

import 'playback_session.dart';

/// What a shuffle puts in order: [songIds], which go into the queue from [firstIndex] on, right
/// after [followsSongId].
@immutable
class ShufflePart {
  const ShufflePart({required this.firstIndex, required this.followsSongId, required this.songIds});

  final int firstIndex;
  final int? followsSongId;
  final List<int> songIds;

  @override
  bool operator ==(Object other) =>
      other is ShufflePart &&
      other.firstIndex == firstIndex &&
      other.followsSongId == followsSongId &&
      const ListEquality<int>().equals(other.songIds, songIds);

  @override
  int get hashCode =>
      Object.hash(firstIndex, followsSongId, const ListEquality<int>().hash(songIds));
}

/// How often an order is worked out from the start before the last one is only adjusted.
const int _fullAttempts = 3;

/// After this many attempts in all, the shuffle fails.
const int _maxAttempts = 10;

/// Works out an order for [part] and checks with [read] that the queue still is as it was: the
/// user can add songs, and the next song can start, while a large list is worked out. When it is
/// not, the order is worked out again for what is there now. Once that happened [_fullAttempts]
/// times, the last order is adjusted to the songs there are, which takes no time.
///
/// Returns null as soon as [isObsolete] says that nobody needs the order any more. Throws a
/// [StateError] when the queue changes at every one of [_maxAttempts] attempts.
Future<({ShufflePart part, List<int> order})?> orderForQueueAsItIs(
  ShufflePart part, {
  required Future<ShufflePart> Function() read,
  required Future<List<int>> Function(ShufflePart part) workOut,
  required bool Function() isObsolete,
}) async {
  var order = const <int>[];
  for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
    order = attempt <= _fullAttempts ? await workOut(part) : adjustedOrder(order, part.songIds);
    if (isObsolete()) return null;
    final now = await read();
    if (isObsolete()) return null;
    if (now == part) return (part: part, order: order);
    part = now;
  }
  throw StateError('The queue changed at each of $_maxAttempts attempts to shuffle it.');
}

/// Each entry of [songIds] once: in the order of [order] as far as they are in it, the others
/// after them.
List<int> adjustedOrder(List<int> order, List<int> songIds) {
  final leftCount = <int, int>{};
  for (final id in songIds) {
    leftCount[id] = (leftCount[id] ?? 0) + 1;
  }
  final adjusted = <int>[];
  for (final id in [...order, ...songIds]) {
    final count = leftCount[id] ?? 0;
    if (count == 0) continue;
    leftCount[id] = count - 1;
    adjusted.add(id);
  }
  return adjusted;
}

/// Songs the user added to the queue with Play next ([next]) and Add to end of queue ([toEnd]).
typedef AddedSongs = ({List<int> next, List<int> toEnd});

/// The songs that are marked as added in [now] but were not in [before], in [queue] order.
AddedSongs songsAddedSince(PlaybackSession before, PlaybackSession now, List<int> queue) {
  List<int> added(Set<int> marked, Set<int> markedBefore) {
    final songIds = marked.difference(markedBefore);
    return {...queue.where(songIds.contains), ...songIds}.toList();
  }

  return (
    next: added(now.addedByYouSongIds, before.addedByYouSongIds),
    toEnd: added(now.addedToEndSongIds, before.addedToEndSongIds),
  );
}

/// [order] with [added]: the first [playedCount] songs stay in front, then the songs to play next
/// (moved there when the order has them already), and the others at the end.
List<int> withAddedSongs(List<int> order, AddedSongs added, {required int playedCount}) {
  final rest = order.sublist(playedCount);
  added.next.forEach(rest.remove);
  return [...order.take(playedCount), ...added.next, ...rest, ...added.toEnd];
}
