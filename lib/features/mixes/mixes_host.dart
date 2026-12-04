import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the sound mix pages need from the player, filled in by the app (an adapter over the
/// player bar's `PlayerController`). Features never import each other, so this seam stands in.
abstract interface class MixesHost {
  /// Plays [songIds] as a new queue named [listName]. [shuffle] smart-shuffles them.
  Future<void> playSongs(
    List<int> songIds, {
    required String listName,
    int startIndex = 0,
    bool shuffle = false,
  });

  /// Puts the song right after the current one. Returns the undo. Throws when the song is the
  /// one playing now ([isSongPlayingError] is true for that error).
  Future<Future<void> Function()> playNext(int songId);

  /// Puts the song last in the queue. Returns the undo.
  Future<Future<void> Function()> addToEnd(int songId);

  /// Whether [error] from [playNext] or [addToEnd] means "this song is playing now".
  bool isSongPlayingError(Object error);
}

/// Fails loudly until the app wires the real host.
class UnwiredMixesHost implements MixesHost {
  const UnwiredMixesHost();

  static Never _unwired() => throw StateError(
    'mixesHostProvider is not wired: override it in lib/app with the player.',
  );

  @override
  Future<void> playSongs(
    List<int> songIds, {
    required String listName,
    int startIndex = 0,
    bool shuffle = false,
  }) async => _unwired();

  @override
  Future<Future<void> Function()> playNext(int songId) async => _unwired();

  @override
  Future<Future<void> Function()> addToEnd(int songId) async => _unwired();

  @override
  bool isSongPlayingError(Object error) => false;
}

final mixesHostProvider = Provider<MixesHost>(
  (ref) => const UnwiredMixesHost(),
);
