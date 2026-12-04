import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Undoes one queue change.
typedef QueueUndo = Future<void> Function();

/// What the Queue page shows beyond the player: the list name, smart shuffle, and the songs the
/// user added with Play next. The app fills it from the player bar's `PlaybackSession`.
@immutable
class QueueSession {
  const QueueSession({
    this.listName,
    this.isShuffleOn = false,
    this.addedByYouSongIds = const {},
  });

  final String? listName;
  final bool isShuffleOn;
  final Set<int> addedByYouSongIds;

  @override
  bool operator ==(Object other) =>
      other is QueueSession &&
      other.listName == listName &&
      other.isShuffleOn == isShuffleOn &&
      const SetEquality<int>().equals(
        other.addedByYouSongIds,
        addedByYouSongIds,
      );

  @override
  int get hashCode => Object.hash(
    listName,
    isShuffleOn,
    const SetEquality<int>().hash(addedByYouSongIds),
  );
}

/// The queue changes that also update the session (an adapter over the player bar's
/// `PlayerController`, filled in by the app). Features never import each other.
abstract interface class QueueHost {
  Future<void> setShuffle(bool isOn);

  /// Moves the song right after the current one, as "added by you". Returns the undo.
  Future<QueueUndo> playNext(int songId);

  /// Puts [songIds] right after the current song, in order.
  Future<void> playAllNext(List<int> songIds);

  /// Removes the song at [queueIndex]. Returns the undo.
  Future<QueueUndo> removeAt(int queueIndex);

  /// Fills the queue after the current song from the whole library, smart-shuffled, playing
  /// from [listName] (the empty queue's "Turn on smart shuffle").
  Future<void> shuffleWholeLibrary({required String listName});
}

/// Fails loudly until the app wires the real host.
class UnwiredQueueHost implements QueueHost {
  const UnwiredQueueHost();

  static Never _unwired() => throw StateError(
    'queueHostProvider is not wired: override it in lib/app.',
  );

  @override
  Future<void> setShuffle(bool isOn) async => _unwired();

  @override
  Future<QueueUndo> playNext(int songId) async => _unwired();

  @override
  Future<void> playAllNext(List<int> songIds) async => _unwired();

  @override
  Future<QueueUndo> removeAt(int queueIndex) async => _unwired();

  @override
  Future<void> shuffleWholeLibrary({required String listName}) async =>
      _unwired();
}

final queueHostProvider = Provider<QueueHost>(
  (ref) => const UnwiredQueueHost(),
);

/// The session; the app overrides it with one that follows the player bar's controller.
final queueSessionProvider = Provider<QueueSession>(
  (ref) => const QueueSession(),
);
