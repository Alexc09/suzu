import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

import '../../core/shuffle/shuffle_choice.dart';

/// What the app knows about the queue beyond the player's own state: which list it came from,
/// the shuffle kind and scope, the list's own order (to undo shuffle), and the songs the user
/// added with Play next (spec §6.10, §6.11).
@immutable
class PlaybackSession {
  const PlaybackSession({
    this.listName,
    this.shuffleKind = ShuffleKind.off,
    this.shuffleScope = ShuffleScope.thisList,
    this.listSongIds = const [],
    this.addedByYouSongIds = const {},
  });

  /// "Playing from" this list name. Null before anything was played.
  final String? listName;
  final ShuffleKind shuffleKind;

  /// Which songs the shuffle uses: the list played, or the whole library.
  final ShuffleScope shuffleScope;

  bool get isShuffleOn => shuffleKind != ShuffleKind.off;

  /// The list that was played, in its own order.
  final List<int> listSongIds;

  /// Songs added with Play next that have not started yet.
  final Set<int> addedByYouSongIds;

  PlaybackSession copyWith({
    ShuffleKind? shuffleKind,
    Set<int>? addedByYouSongIds,
  }) => PlaybackSession(
    listName: listName,
    shuffleKind: shuffleKind ?? this.shuffleKind,
    shuffleScope: shuffleScope,
    listSongIds: listSongIds,
    addedByYouSongIds: addedByYouSongIds ?? this.addedByYouSongIds,
  );

  @override
  bool operator ==(Object other) =>
      other is PlaybackSession &&
      other.listName == listName &&
      other.shuffleKind == shuffleKind &&
      other.shuffleScope == shuffleScope &&
      const ListEquality<int>().equals(other.listSongIds, listSongIds) &&
      const SetEquality<int>().equals(
        other.addedByYouSongIds,
        addedByYouSongIds,
      );

  @override
  int get hashCode => Object.hash(
    listName,
    shuffleKind,
    shuffleScope,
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
