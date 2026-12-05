import 'package:flutter/foundation.dart';

import 'song_play_event.dart';

/// A song that finished or was skipped, recorded by the playback service. It waits on the
/// Kotlin side until Flutter saves it and confirms its [playKey].
@immutable
class FinishedPlay {
  const FinishedPlay({
    required this.playKey,
    required this.songId,
    required this.startedAt,
    required this.playedMs,
    required this.outcome,
  });

  /// Unique per play, so a play taken twice is saved once.
  final String playKey;
  final int songId;

  /// When it first started playing.
  final DateTime startedAt;

  /// Time it really played, pauses and seeks left out.
  final int playedMs;
  final SongPlayOutcome outcome;

  @override
  bool operator ==(Object other) =>
      other is FinishedPlay &&
      other.playKey == playKey &&
      other.songId == songId &&
      other.startedAt == startedAt &&
      other.playedMs == playedMs &&
      other.outcome == outcome;

  @override
  int get hashCode =>
      Object.hash(playKey, songId, startedAt, playedMs, outcome);

  @override
  String toString() =>
      'FinishedPlay($playKey, song $songId, ${outcome.name}, $playedMs ms at $startedAt)';
}
