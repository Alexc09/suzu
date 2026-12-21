import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/shuffle/list_source.dart';

/// What the sound mix pages need from the player, filled in by the app (an adapter over the
/// player bar's `PlayerController`). Features never import each other, so this seam stands in.
abstract interface class MixesHost {
  /// Plays [songIds] as a new queue named [listName]; [source] (always [ListSource.mix]) and
  /// [listId] (the mix's index) let "Playing from" open its page. [source] has no default: the
  /// app's host also serves Home, and a default here would not apply to it (Dart uses the
  /// implementing method's own default), so a page that left it out played from "other".
  Future<void> playSongs(
    List<int> songIds, {
    required String listName,
    int startIndex = 0,
    required ListSource source,
    int? listId,
  });

  /// The Shuffle button: plays [songIds] in a plain Shuffle, or opens the Shuffle sheet first
  /// when [withOptions] (the ▾ part or a long-press).
  Future<void> shuffleSongs(
    BuildContext context,
    List<int> songIds, {
    required String listName,
    bool withOptions = false,
    required ListSource source,
    int? listId,
  });

  /// ⋮ › Export: a playlist file, or a .zip with the songs.
  void exportMix(BuildContext context, {required String title, required List<int> songIds});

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

  static Never _unwired() =>
      throw StateError('mixesHostProvider is not wired: override it in lib/app with the player.');

  @override
  Future<void> playSongs(
    List<int> songIds, {
    required String listName,
    int startIndex = 0,
    required ListSource source,
    int? listId,
  }) async => _unwired();

  @override
  Future<void> shuffleSongs(
    BuildContext context,
    List<int> songIds, {
    required String listName,
    bool withOptions = false,
    required ListSource source,
    int? listId,
  }) async => _unwired();

  @override
  void exportMix(BuildContext context, {required String title, required List<int> songIds}) =>
      _unwired();

  @override
  Future<Future<void> Function()> playNext(int songId) async => _unwired();

  @override
  Future<Future<void> Function()> addToEnd(int songId) async => _unwired();

  @override
  bool isSongPlayingError(Object error) => false;
}

final mixesHostProvider = Provider<MixesHost>((ref) => const UnwiredMixesHost());
