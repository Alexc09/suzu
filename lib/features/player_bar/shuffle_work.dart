import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show immutable;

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

/// What the user adds to the queue while a shuffled order is worked out. It is written down here
/// as it happens: the marks of the session also change for other reasons (the session of the last
/// run comes back), and do not change when a marked song is added again.
class AddedMeanwhile {
  final List<_Addition> _additions = [];

  /// Play next. Returns what takes [songIds] out again (the undo).
  void Function() addNext(Set<int> songIds) => _add(songIds, isNext: true);

  /// Add to end of queue. Returns what takes [songIds] out again (the undo).
  void Function() addToEnd(Iterable<int> songIds) => _add(songIds, isNext: false);

  void Function() _add(Iterable<int> songIds, {required bool isNext}) {
    final added = [for (final songId in songIds) _Addition(songId, isNext: isNext)];
    _additions.addAll(added);
    return () => _additions.removeWhere(added.contains);
  }

  /// [songIds] left the queue, or play now. Returns what puts them back (the undo).
  void Function() remove(Set<int> songIds) {
    final removed = [
      for (final addition in _additions)
        if (songIds.contains(addition.songId)) addition,
    ];
    _additions.removeWhere(removed.contains);
    return () => _additions.addAll(removed);
  }

  /// The songs added, in [queue] order. Play next after Add to end moves the song.
  AddedSongs songs(List<int> queue) {
    final next = <int>{};
    final toEnd = <int>{};
    for (final addition in _additions) {
      (addition.isNext ? next : toEnd).add(addition.songId);
      if (addition.isNext) toEnd.remove(addition.songId);
    }
    List<int> inQueueOrder(Set<int> songIds) =>
        {...queue.where(songIds.contains), ...songIds}.toList();
    return (next: inQueueOrder(next), toEnd: inQueueOrder(toEnd));
  }
}

/// One song added once; two of the same song are not equal, so an undo takes out only its own.
class _Addition {
  _Addition(this.songId, {required this.isNext});

  final int songId;
  final bool isNext;
}

/// [order] with [added]: the first [playedCount] songs stay in front, then the songs to play next
/// (moved there when the order has them already), and the others at the end.
List<int> withAddedSongs(List<int> order, AddedSongs added, {required int playedCount}) {
  final rest = order.sublist(playedCount);
  added.next.forEach(rest.remove);
  return [...order.take(playedCount), ...added.next, ...rest, ...added.toEnd];
}
