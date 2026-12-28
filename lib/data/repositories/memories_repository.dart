import 'package:flutter/foundation.dart';

import '../clock.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../logic/memory_facts.dart';
import '../logic/memory_periods.dart';
import '../queries/play_event_queries.dart';

export '../logic/memory_facts.dart' show RepeatedSong;
export '../logic/memory_periods.dart' show MemoryAge, MemoryPeriod, MemorySpan;
export '../queries/play_event_queries.dart' show PlaysMark;

/// Suzu did not exist before: an earlier play was saved with a wrong clock.
final DateTime earliestPossiblePlay = DateTime(2025);

/// Which pages Memories has.
@immutable
class MemoriesOverview {
  const MemoriesOverview({
    required this.age,
    required this.today,
    required this.periods,
    required this.firstPlayAt,
  });

  final MemoryAge age;

  /// The first moment of today.
  final DateTime today;

  /// Those with plays, newest first: weeks while [age] is under a month, months after that.
  final List<MemoryPeriod> periods;

  /// Null without any play.
  final DateTime? firstPlayAt;

  /// It is not over yet ("So far").
  bool isSoFar(MemoryPeriod period) => period.contains(today);

  /// The user's first week or month with Suzu.
  bool isFirst(MemoryPeriod period) => switch (firstPlayAt) {
    final first? => period.contains(first),
    null => false,
  };
}

/// What one page of Memories tells. [mostPlayed]: every song played then, the most played first.
/// [mostRepeated] is null when no song was played twice on one day.
typedef MemoryFacts = ({
  int listeningMs,
  List<SongPlayCount> mostPlayed,
  RepeatedSong? mostRepeated,
  List<int> firstHeardSongIds,
});

/// What Memories reads from the play events. Plays that seem to begin after today, or before
/// [earliestPossiblePlay], are left out.
class MemoriesRepository {
  MemoriesRepository(this._db, this._clock, this._rule);

  final AppDatabase _db;
  final Clock _clock;
  final PlayTuning _rule;

  PlayEventQueries get _plays => _db.playEventQueries;

  Future<MemoriesOverview> overview() async {
    final now = _clock();
    final first = await _plays.firstPlayAt(
      _rule,
      from: earliestPossiblePlay,
      before: endOfToday(now),
    );
    final age = memoryAgeOf(firstPlayAt: first, now: now);
    final span = age == MemoryAge.underAMonth ? MemorySpan.week : MemorySpan.month;
    final all = first == null
        ? const <MemoryPeriod>[]
        : memoryPeriodsBetween(span, firstPlayAt: first, now: now);
    final hasPlays = await _plays.hasPlaysIn(_rule, [
      for (final period in all) (start: _startOf(period), end: _endOf(period, now)),
    ]);
    return MemoriesOverview(
      age: age,
      today: DateTime(now.year, now.month, now.day),
      periods: [
        for (final (i, period) in all.indexed)
          if (hasPlays[i]) period,
      ],
      firstPlayAt: first,
    );
  }

  Future<MemoryFacts> factsOf(MemoryPeriod period) async {
    final before = _endOf(period, _clock());
    // A song that began before midnight of the first day may have played into it.
    final dayBefore = period.previous.lastDay;
    final rows = await _plays.playsBetween(_rule, dayBefore, before);
    final inPeriod = [
      for (final play in rows)
        if (period.contains(play.startedAt)) play,
    ];
    return (
      listeningMs: listeningMsIn(period, rows),
      mostPlayed: _countsOf(rankedByPlays(inPeriod)),
      mostRepeated: mostRepeatedOf(inPeriod),
      firstHeardSongIds: await _plays.songIdsFirstPlayedBetween(
        _rule,
        period.start,
        before,
        earliest: earliestPossiblePlay,
      ),
    );
  }

  /// The songs played on [day] that are still here, the most played first.
  Future<List<SongPlayCount>> mostPlayedOn(DateTime day) async =>
      _countsOf(rankedByPlays(await _plays.playsBetween(_rule, day, endOfToday(day))));

  /// Changes when a play that began before [end] comes or goes: only then can the facts of a period
  /// that ends there change. Later plays don't matter to it.
  Stream<PlaysMark> watchPlaysBefore(DateTime end) =>
      _plays.watchPlaysMark(earliestPossiblePlay, end);

  DateTime _startOf(MemoryPeriod period) =>
      period.start.isBefore(earliestPossiblePlay) ? earliestPossiblePlay : period.start;

  DateTime _endOf(MemoryPeriod period, DateTime now) {
    final end = endOfToday(now);
    return period.end.isAfter(end) ? end : period.end;
  }

  List<SongPlayCount> _countsOf(List<PlayedSong> songs) => [
    for (final song in songs) SongPlayCount(song.songId, song.playCount),
  ];
}
