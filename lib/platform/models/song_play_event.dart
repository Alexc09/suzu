import 'package:flutter/foundation.dart';

enum SongPlayOutcome { completed, skipped }

/// A song stopped being the current song, for play stats.
@immutable
class SongPlayEvent {
  const SongPlayEvent({
    required this.songId,
    required this.playedMs,
    required this.outcome,
  });

  final int songId;

  /// Time it really played, pauses and seeks left out.
  final int playedMs;
  final SongPlayOutcome outcome;

  @override
  bool operator ==(Object other) =>
      other is SongPlayEvent &&
      other.songId == songId &&
      other.playedMs == playedMs &&
      other.outcome == outcome;

  @override
  int get hashCode => Object.hash(songId, playedMs, outcome);

  @override
  String toString() => 'SongPlayEvent($songId, ${outcome.name}, $playedMs ms)';
}
