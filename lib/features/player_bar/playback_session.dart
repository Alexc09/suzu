import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

import '../../core/shuffle/list_source.dart';
import '../../core/shuffle/shuffle_choice.dart';

/// What the app knows about the queue beyond the player's own state: which list it came from,
/// the shuffle kind, whether the list is the whole library, the list's own order (to undo shuffle), and the songs the user
/// added with Play next (spec §6.10, §6.11).
@immutable
class PlaybackSession {
  const PlaybackSession({
    this.listName,
    this.shuffleKind = ShuffleKind.off,
    this.isWholeLibrary = false,
    this.listSongIds = const [],
    this.addedByYouSongIds = const {},
    this.addedToEndSongIds = const {},
    this.source = ListSource.other,
    this.listId,
    this.listKey,
  });

  /// "Playing from" this list name. Null before anything was played.
  final String? listName;
  final ShuffleKind shuffleKind;

  /// The list played holds every library song (user decision 2026-12-05: a shuffle covers the
  /// list the user started from, and only Library › Songs with no filter is the whole library).
  final bool isWholeLibrary;

  /// What kind of list it is, for the shuffle snackbar ("6 songs from playlist “Late night”").
  final ListSource source;

  /// Which playlist, smart playlist or mix (its index) it is ([source] says which). Null for every
  /// other list, and for a session saved before ids were kept.
  final int? listId;

  /// Which style, language, mood or instrument it is, by its stored name (the one shown can be
  /// worded for the reader). Null for every other list.
  final String? listKey;

  bool get isShuffleOn => shuffleKind != ShuffleKind.off;

  /// The list that was played, in its own order.
  final List<int> listSongIds;

  /// Songs added with Play next that have not started yet.
  final Set<int> addedByYouSongIds;

  /// Songs added with Add to end of queue that have not started yet: their Up next rows carry the
  /// "Added by you" tag.
  final Set<int> addedToEndSongIds;

  PlaybackSession copyWith({
    String? listName,
    int? listId,
    ShuffleKind? shuffleKind,
    Set<int>? addedByYouSongIds,
    Set<int>? addedToEndSongIds,
  }) => PlaybackSession(
    listName: listName ?? this.listName,
    shuffleKind: shuffleKind ?? this.shuffleKind,
    isWholeLibrary: isWholeLibrary,
    listSongIds: listSongIds,
    addedByYouSongIds: addedByYouSongIds ?? this.addedByYouSongIds,
    addedToEndSongIds: addedToEndSongIds ?? this.addedToEndSongIds,
    source: source,
    listId: listId ?? this.listId,
    listKey: listKey,
  );

  @override
  bool operator ==(Object other) =>
      other is PlaybackSession &&
      other.listName == listName &&
      other.shuffleKind == shuffleKind &&
      other.isWholeLibrary == isWholeLibrary &&
      other.source == source &&
      other.listId == listId &&
      other.listKey == listKey &&
      const ListEquality<int>().equals(other.listSongIds, listSongIds) &&
      const SetEquality<int>().equals(other.addedByYouSongIds, addedByYouSongIds) &&
      const SetEquality<int>().equals(other.addedToEndSongIds, addedToEndSongIds);

  @override
  int get hashCode => Object.hash(
    listName,
    shuffleKind,
    isWholeLibrary,
    source,
    listId,
    listKey,
    const ListEquality<int>().hash(listSongIds),
    const SetEquality<int>().hash(addedByYouSongIds),
    const SetEquality<int>().hash(addedToEndSongIds),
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
