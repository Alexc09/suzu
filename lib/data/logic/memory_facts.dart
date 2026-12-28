import 'package:flutter/foundation.dart';

import 'listening_table.dart';
import 'memory_periods.dart';

/// A finished or skipped song as Memories needs it. [isCounted]: it is a play by the play rule and
/// its song's file is here. [playedMs] is listening time in any case, as on Stats.
typedef MemoryPlay = ({int songId, DateTime startedAt, int playedMs, bool isCounted});

/// A song played again and again on one day.
@immutable
class RepeatedSong {
  const RepeatedSong({required this.songId, required this.day, required this.playCount});

  final int songId;

  /// The first moment of the day.
  final DateTime day;
  final int playCount;

  @override
  bool operator ==(Object other) =>
      other is RepeatedSong &&
      other.songId == songId &&
      other.day == day &&
      other.playCount == playCount;

  @override
  int get hashCode => Object.hash(songId, day, playCount);

  @override
  String toString() => 'RepeatedSong($songId, $day, $playCount)';
}

typedef PlayedSong = ({int songId, int playCount});

/// The songs with a counted play, the most played first. Of equal ones the lowest song id, as in
/// Stats.
List<PlayedSong> rankedByPlays(Iterable<MemoryPlay> plays) {
  final counts = <int, int>{};
  for (final play in plays) {
    if (play.isCounted) counts[play.songId] = (counts[play.songId] ?? 0) + 1;
  }
  return [
    for (final MapEntry(key: songId, value: playCount) in counts.entries)
      (songId: songId, playCount: playCount),
  ]..sort((a, b) {
    final byPlays = b.playCount.compareTo(a.playCount);
    return byPlays != 0 ? byPlays : a.songId.compareTo(b.songId);
  });
}

/// The first of [rankedByPlays], or null without any.
PlayedSong? mostPlayedOf(Iterable<MemoryPlay> plays) => rankedByPlays(plays).firstOrNull;

/// The song played most often on one day, or null when none was played twice on a day. Of equal ones
/// the earliest day, so a later day must beat it to take its place; then the lowest song id.
RepeatedSong? mostRepeatedOf(Iterable<MemoryPlay> plays) {
  final playsByDay = <DateTime, List<MemoryPlay>>{};
  for (final play in plays) {
    final at = play.startedAt.toLocal();
    playsByDay.putIfAbsent(DateTime(at.year, at.month, at.day), () => []).add(play);
  }
  RepeatedSong? best;
  for (final day in playsByDay.keys.toList()..sort()) {
    final top = mostPlayedOf(playsByDay[day]!);
    if (top != null && top.playCount > (best?.playCount ?? 1)) {
      best = RepeatedSong(songId: top.songId, day: day, playCount: top.playCount);
    }
  }
  return best;
}

/// The time listened within [period]. [plays] also has the day before it: a song that began before
/// midnight may have played into it.
int listeningMsIn(MemoryPeriod period, Iterable<MemoryPlay> plays) => ListeningTable.of(
  [for (final play in plays) (startedAt: play.startedAt, playedMs: play.playedMs)],
  now: period.lastDay,
  dayCount: period.dayCount,
).totalMs;
