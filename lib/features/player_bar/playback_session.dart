import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

/// What the app knows about the queue beyond the player's own state: which list it came from,
/// whether smart shuffle is on, the list's own order (to undo shuffle), and the songs the user
/// added with Play next (spec §6.10, §6.11).
@immutable
class PlaybackSession {
  const PlaybackSession({
    this.listName,
    this.isShuffleOn = false,
    this.listSongIds = const [],
    this.addedByYouSongIds = const {},
  });

  /// "Playing from" this list name. Null before anything was played.
  final String? listName;
  final bool isShuffleOn;

  /// The list that was played, in its own order.
  final List<int> listSongIds;

  /// Songs added with Play next that have not started yet.
  final Set<int> addedByYouSongIds;

  PlaybackSession copyWith({bool? isShuffleOn, Set<int>? addedByYouSongIds}) =>
      PlaybackSession(
        listName: listName,
        isShuffleOn: isShuffleOn ?? this.isShuffleOn,
        listSongIds: listSongIds,
        addedByYouSongIds: addedByYouSongIds ?? this.addedByYouSongIds,
      );

  @override
  bool operator ==(Object other) =>
      other is PlaybackSession &&
      other.listName == listName &&
      other.isShuffleOn == isShuffleOn &&
      const ListEquality<int>().equals(other.listSongIds, listSongIds) &&
      const SetEquality<int>().equals(
        other.addedByYouSongIds,
        addedByYouSongIds,
      );

  @override
  int get hashCode => Object.hash(
    listName,
    isShuffleOn,
    const ListEquality<int>().hash(listSongIds),
    const SetEquality<int>().hash(addedByYouSongIds),
  );
}

/// How many songs right after the current one form the "Added by you" group: the run of
/// upcoming songs that are in [addedByYouSongIds] (spec §6.10).
int addedByYouRunLength({
  required List<int> queueSongIds,
  required int currentIndex,
  required Set<int> addedByYouSongIds,
}) {
  var count = 0;
  for (var i = currentIndex + 1; i < queueSongIds.length; i++) {
    if (!addedByYouSongIds.contains(queueSongIds[i])) break;
    count++;
  }
  return count;
}

/// The moves that turn [current] into [target] (same songs, other order) with "move item from
/// → to" steps, offset by [firstIndex] in the whole queue. At most one move per song.
List<(int from, int to)> movesToReorder(
  List<int> current,
  List<int> target,
  int firstIndex,
) {
  if (current.length != target.length) {
    throw ArgumentError(
      'The new order must hold the same ${current.length} songs.',
    );
  }
  final working = [...current];
  final moves = <(int, int)>[];
  for (var to = 0; to < target.length; to++) {
    if (working[to] == target[to]) continue;
    final from = working.indexOf(target[to], to);
    if (from < 0) {
      throw ArgumentError('Song ${target[to]} is not in the current order.');
    }
    working.insert(to, working.removeAt(from));
    moves.add((from + firstIndex, to + firstIndex));
  }
  return moves;
}
