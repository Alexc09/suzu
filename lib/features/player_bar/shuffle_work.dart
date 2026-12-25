import 'dart:math';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show immutable;

import '../../core/queue/song_copies.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../data/config/tuning.dart';
import '../../data/database/app_database.dart' show Song;
import '../../data/logic/shuffle_orders.dart';
import '../../data/repositories/library_repository.dart';
import '../../data/repositories/sound_repository.dart';
import 'playback_session.dart';
import 'queue_edits.dart';

/// What a shuffle puts in order: [songIds], which go into the queue right after the last of
/// [followsSongIds]. Those end before [firstIndex] now.
@immutable
class ShufflePart {
  const ShufflePart({
    required this.firstIndex,
    required this.followsSongIds,
    required this.songIds,
    this.songIdsBefore = const [],
  });

  final int firstIndex;

  /// The song that plays and the ones the user added after it.
  final List<int> followsSongIds;
  final List<int> songIds;

  /// The queue before the song that plays. Only a shuffle of the whole list needs it: some of
  /// [songIds] come from there.
  final List<int> songIdsBefore;

  @override
  bool operator ==(Object other) =>
      other is ShufflePart &&
      other.firstIndex == firstIndex &&
      const ListEquality<int>().equals(other.followsSongIds, followsSongIds) &&
      const ListEquality<int>().equals(other.songIds, songIds) &&
      const ListEquality<int>().equals(other.songIdsBefore, songIdsBefore);

  @override
  int get hashCode => Object.hash(
    firstIndex,
    const ListEquality<int>().hash(followsSongIds),
    const ListEquality<int>().hash(songIds),
    const ListEquality<int>().hash(songIdsBefore),
  );
}

/// How often an order is worked out from the start before the last one is only adjusted.
const int _fullAttempts = 3;

/// After this many attempts in all, the shuffle fails.
const int _maxAttempts = 10;

/// Works out an order for [part] and puts it in the queue with [write], if the queue still is as it
/// was by [read]: the user can add songs, and the next song can start, while a large list is worked
/// out. When it is not, the order is worked out again for what is there now. Once that happened
/// [_fullAttempts] times, the last order is adjusted to the songs there are, which takes no time.
///
/// The last read and the write run as one queue edit ([edits]), so no other edit gets between them.
///
/// Returns false as soon as [isObsolete] says that nobody needs the order any more. Throws a
/// [StateError] when the queue changes at every one of [_maxAttempts] attempts.
Future<bool> orderQueueAsItIs(
  ShufflePart part, {
  required QueueEdits edits,
  required Future<ShufflePart> Function() read,
  required Future<List<int>> Function(ShufflePart part) workOut,
  required bool Function() isObsolete,
  required Future<void> Function(ShufflePart part, List<int> order) write,
}) async {
  var order = const <int>[];
  for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
    order = attempt <= _fullAttempts ? await workOut(part) : adjustedOrder(order, part.songIds);
    if (isObsolete()) return false;
    final now = await edits.run(() async {
      final now = await read();
      if (isObsolete()) return null;
      if (now == part) await write(part, order);
      return now;
    });
    if (now == null) return false;
    if (now == part) return true;
    part = now;
  }
  throw StateError('The queue changed at each of $_maxAttempts attempts to shuffle it.');
}

/// [songIds] in a [kind] shuffled order. "Shuffle by similarity" goes on from [followsSongIds], the
/// songs before them from the one that plays on, and runs in a background isolate. Only that one
/// needs [sound].
Future<List<int>> shuffledOrder(
  List<int> songIds,
  ShuffleKind kind, {
  required Random random,
  required Tuning tuning,
  required SoundRepository Function() sound,
  List<int> followsSongIds = const [],
}) async {
  switch (kind) {
    case ShuffleKind.off:
      throw ArgumentError.value(kind, 'kind', 'Off is not a shuffled order');
    case ShuffleKind.random:
      return randomOrder(songIds, random);
    case ShuffleKind.similarity:
      return similarityOrderInBackground(
        matrix: await sound().embeddingMatrix(),
        songIds: songIds,
        pickFromTop: tuning.queue.similarityShuffleTopCount,
        fitInPercent: tuning.queue.similarityShuffleFitInPercent,
        twinSimilarity: tuning.mixes.duplicateSimilarity,
        randomSeed: random.nextInt(_maxRandomSeed),
        followsSongIds: followsSongIds,
      );
  }
}

/// Seeds for the background shuffle stay below 2^31, which every platform's Random takes.
const int _maxRandomSeed = 1 << 31;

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
  int _addedCount = 0;

  /// What is added from now on is `since` this number (see [songs]).
  int get mark => _addedCount;

  /// Play next. Returns what takes [songIds] out again (the undo).
  void Function() addNext(Set<int> songIds) => _add(songIds, isNext: true);

  /// Add to end of queue. Returns what takes [songIds] out again (the undo).
  void Function() addToEnd(Iterable<int> songIds) => _add(songIds, isNext: false);

  void Function() _add(Iterable<int> songIds, {required bool isNext}) {
    final added = [
      for (final songId in songIds) _Addition(songId, isNext: isNext, number: _addedCount++),
    ];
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

  /// The songs added after [since] was the [mark], in [queue] order. Play next after Add to end
  /// moves the song.
  AddedSongs songs(List<int> queue, {required int since}) {
    final next = <int>{};
    final toEnd = <int>{};
    for (final addition in _additions.where((addition) => addition.number >= since)) {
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
  _Addition(this.songId, {required this.isNext, required this.number});

  final int songId;
  final bool isNext;
  final int number;
}

/// [order] with [added]: the first [playedCount] songs stay in front, then the songs to play next
/// (moved there when the order has them already), and the others at the end.
List<int> withAddedSongs(List<int> order, AddedSongs added, {required int playedCount}) {
  final rest = order.sublist(playedCount);
  added.next.forEach(rest.remove);
  return [...order.take(playedCount), ...added.next, ...rest, ...added.toEnd];
}

/// [songs] with the rows of [added] that are not among them, read from [library].
Future<List<Song>> withRowsOf(
  AddedSongs added,
  List<Song> songs, {
  required LibraryRepository library,
}) async {
  final missing = {...added.next, ...added.toEnd}.difference({for (final song in songs) song.id});
  if (missing.isEmpty) return songs;
  return [...songs, ...await library.songsByIds(missing)];
}

extension AddedMeanwhileMarks on PlaybackSession {
  /// With the marks of [added], whose songs [withAddedSongs] put at [firstIndex] and at the end of
  /// [queue].
  PlaybackSession withAddedMeanwhile(
    AddedSongs added, {
    required List<int> queue,
    required int firstIndex,
  }) {
    final copies = copiesIn(queue);
    return copyWith(
      playNextCopies: copies.skip(firstIndex).take(added.next.length).toSet(),
      addedToEndCopies: copies.skip(queue.length - added.toEnd.length).toSet(),
    );
  }
}
