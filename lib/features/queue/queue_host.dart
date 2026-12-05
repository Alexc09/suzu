import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/shuffle/shuffle_choice.dart';

/// Undoes one queue change.
typedef QueueUndo = Future<void> Function();

/// What the Queue page shows beyond the player: the list name, the shuffle kind, and the songs the
/// user added with Play next. The app fills it from the player bar's `PlaybackSession`.
@immutable
class QueueSession {
  const QueueSession({
    this.listName,
    this.shuffleKind = ShuffleKind.off,
    this.addedByYouSongIds = const {},
  });

  final String? listName;
  final ShuffleKind shuffleKind;
  final Set<int> addedByYouSongIds;

  @override
  bool operator ==(Object other) =>
      other is QueueSession &&
      other.listName == listName &&
      other.shuffleKind == shuffleKind &&
      const SetEquality<int>().equals(
        other.addedByYouSongIds,
        addedByYouSongIds,
      );

  @override
  int get hashCode => Object.hash(
    listName,
    shuffleKind,
    const SetEquality<int>().hash(addedByYouSongIds),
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

  /// Removes the song at [queueIndex]. Returns the undo.
  Future<QueueUndo> removeAt(int queueIndex);
}

/// Fails loudly until the app wires the real host.
class UnwiredQueueHost implements QueueHost {
  const UnwiredQueueHost();

  static Never _unwired() => throw StateError(
    'queueHostProvider is not wired: override it in lib/app.',
  );

  @override
  Future<void> chooseShuffle(BuildContext context) async => _unwired();

  @override
  Future<void> shuffleWholeLibrary(BuildContext context) async => _unwired();

  @override
  Future<QueueUndo> playNext(int songId) async => _unwired();

  @override
  Future<void> playAllNext(List<int> songIds) async => _unwired();

  @override
  Future<QueueUndo> removeAt(int queueIndex) async => _unwired();
}

final queueHostProvider = Provider<QueueHost>(
  (ref) => const UnwiredQueueHost(),
);

/// The session; the app overrides it with one that follows the player bar's controller.
final queueSessionProvider = Provider<QueueSession>(
  (ref) => const QueueSession(),
);
