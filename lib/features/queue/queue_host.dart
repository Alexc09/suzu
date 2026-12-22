import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/queue/song_copies.dart';
import '../../core/shuffle/shuffle_choice.dart';

/// Undoes one queue change.
typedef QueueUndo = Future<void> Function();

/// A song and the place in the whole queue where the page showed it; it may have another one by now.
typedef QueuedSong = ({int songId, int queueIndex});

/// What the Queue page shows beyond the player: the list name, the shuffle kind, the songs the
/// user added with Play next and the songs added with Add to end of queue. The app fills it from
/// the player bar's `PlaybackSession`.
@immutable
class QueueSession {
  const QueueSession({
    this.listName,
    this.shuffleKind = ShuffleKind.off,
    this.playNextCopies = const {},
    this.addedToEndCopies = const {},
  });

  final String? listName;
  final ShuffleKind shuffleKind;

  /// Play next songs, these copies of them: the "Added by you" group right after the current song.
  final Set<SongCopy> playNextCopies;

  /// Add to end of queue songs: the Up next rows of these copies carry the "Added by you" tag (design
  /// `tonal-queue.js` row(): `Q.added[id] === 'end'`).
  final Set<SongCopy> addedToEndCopies;

  @override
  bool operator ==(Object other) =>
      other is QueueSession &&
      other.listName == listName &&
      other.shuffleKind == shuffleKind &&
      const SetEquality<SongCopy>().equals(other.playNextCopies, playNextCopies) &&
      const SetEquality<SongCopy>().equals(other.addedToEndCopies, addedToEndCopies);

  @override
  int get hashCode => Object.hash(
    listName,
    shuffleKind,
    const SetEquality<SongCopy>().hash(playNextCopies),
    const SetEquality<SongCopy>().hash(addedToEndCopies),
  );
}

/// The queue changes that also update the session (an adapter over the player bar's
/// `PlayerController`, filled in by the app). Features never import each other.
abstract interface class QueueHost {
  /// The Shuffle row: opens the Shuffle sheet and applies the pick.
  Future<void> chooseShuffle(BuildContext context);

  /// The empty queue's "Shuffle whole library": every other song after the current one, in
  /// random order.
  Future<void> shuffleWholeLibrary(BuildContext context);

  /// Moves the song right after the current one, as "added by you". Returns the undo.
  Future<QueueUndo> playNext(int songId);

  /// Puts [songIds] right after the current song, in order.
  Future<void> playAllNext(List<int> songIds);

  /// Whether [error] means that the song is the one playing now ("This song is playing now").
  bool isSongPlayingError(Object error);

  /// Moves [song] to between the songs [above] and [below] it, each in the order shown.
  Future<void> moveSong(
    QueuedSong song, {
    required List<QueuedSong> above,
    required List<QueuedSong> below,
  });

  /// Removes the song at [queueIndex]. Returns the undo.
  Future<QueueUndo> removeAt(int queueIndex);

  /// Takes the "added by you" songs after the current one out in one change. Returns how many
  /// went and the undo.
  Future<(int count, QueueUndo undo)> clearAddedByYou();
}

/// Fails loudly until the app wires the real host.
class UnwiredQueueHost implements QueueHost {
  const UnwiredQueueHost();

  static Never _unwired() =>
      throw StateError('queueHostProvider is not wired: override it in lib/app.');

  @override
  Future<void> chooseShuffle(BuildContext context) async => _unwired();

  @override
  Future<void> shuffleWholeLibrary(BuildContext context) async => _unwired();

  @override
  Future<QueueUndo> playNext(int songId) async => _unwired();

  @override
  Future<void> playAllNext(List<int> songIds) async => _unwired();

  @override
  bool isSongPlayingError(Object error) => false;

  @override
  Future<void> moveSong(
    QueuedSong song, {
    required List<QueuedSong> above,
    required List<QueuedSong> below,
  }) async => _unwired();

  @override
  Future<QueueUndo> removeAt(int queueIndex) async => _unwired();

  @override
  Future<(int count, QueueUndo undo)> clearAddedByYou() async => _unwired();
}

final queueHostProvider = Provider<QueueHost>((ref) => const UnwiredQueueHost());

/// The session; the app overrides it with one that follows the player bar's controller.
final queueSessionProvider = Provider<QueueSession>((ref) => const QueueSession());
