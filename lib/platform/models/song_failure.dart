import 'package:flutter/foundation.dart';

/// A song the player could not play (a broken or unreadable file, or a player error).
@immutable
class SongFailure {
  const SongFailure({required this.songId, required this.isSkipped});

  final int songId;

  /// The player moved on to the next song; false when it stopped (no next song, or every song
  /// in a row failed).
  final bool isSkipped;

  @override
  bool operator ==(Object other) =>
      other is SongFailure && other.songId == songId && other.isSkipped == isSkipped;

  @override
  int get hashCode => Object.hash(songId, isSkipped);

  @override
  String toString() => 'SongFailure($songId, ${isSkipped ? 'skipped' : 'stopped'})';
}
