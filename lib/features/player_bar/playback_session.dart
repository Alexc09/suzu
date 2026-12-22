import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

import '../../core/queue/song_copies.dart';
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
    this.playNextCopies = const {},
    this.addedToEndCopies = const {},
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

  /// Songs added with Play next that have not started yet: these copies of them, not the others
  /// that the queue may hold.
  final Set<SongCopy> playNextCopies;

  /// Songs added with Add to end of queue that have not started yet: the Up next rows of these
  /// copies carry the "Added by you" tag.
  final Set<SongCopy> addedToEndCopies;

  Set<int> get addedByYouSongIds => {for (final copy in playNextCopies) copy.songId};

  Set<int> get addedToEndSongIds => {for (final copy in addedToEndCopies) copy.songId};

  /// Each place of [queue], with the marks of these copies.
  List<QueuePlace> placesOf(List<int> queue) => [
    for (final copy in copiesIn(queue))
      (
        songId: copy.songId,
        isPlayNext: playNextCopies.contains(copy),
        isAddedToEnd: addedToEndCopies.contains(copy),
      ),
  ];

  /// With the marks of [places], the whole queue as it is now.
  PlaybackSession withPlaces(List<QueuePlace> places) {
    final copies = copiesIn(places.map((place) => place.songId));
    return copyWith(
      playNextCopies: {
        for (final (index, place) in places.indexed)
          if (place.isPlayNext) copies[index],
      },
      addedToEndCopies: {
        for (final (index, place) in places.indexed)
          if (place.isAddedToEnd) copies[index],
      },
    );
  }

  PlaybackSession copyWith({
    String? listName,
    int? listId,
    ShuffleKind? shuffleKind,
    Set<SongCopy>? playNextCopies,
    Set<SongCopy>? addedToEndCopies,
  }) => PlaybackSession(
    listName: listName ?? this.listName,
    shuffleKind: shuffleKind ?? this.shuffleKind,
    isWholeLibrary: isWholeLibrary,
    listSongIds: listSongIds,
    playNextCopies: playNextCopies ?? this.playNextCopies,
    addedToEndCopies: addedToEndCopies ?? this.addedToEndCopies,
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
      const SetEquality<SongCopy>().equals(other.playNextCopies, playNextCopies) &&
      const SetEquality<SongCopy>().equals(other.addedToEndCopies, addedToEndCopies);

  @override
  int get hashCode => Object.hash(
    listName,
    shuffleKind,
    isWholeLibrary,
    source,
    listId,
    listKey,
    const ListEquality<int>().hash(listSongIds),
    const SetEquality<SongCopy>().hash(playNextCopies),
    const SetEquality<SongCopy>().hash(addedToEndCopies),
  );
}

/// The marked copies as saved. A session saved before the copies were counted has no
/// [copyNumbers]: then it is the one that [orElse] picks from the song's [upcoming] copies.
Set<SongCopy> savedCopies(
  List<int> songIds,
  List<int> copyNumbers, {
  required SongCopy Function(Iterable<SongCopy> copies) orElse,
  required List<SongCopy> upcoming,
}) {
  if (copyNumbers.length == songIds.length) {
    return {for (final (index, id) in songIds.indexed) (songId: id, copy: copyNumbers[index])};
  }
  final copies = <int, List<SongCopy>>{};
  for (final copy in upcoming) {
    (copies[copy.songId] ??= []).add(copy);
  }
  return {
    for (final id in songIds)
      if (copies[id] case final ofSong?) orElse(ofSong),
  };
}
