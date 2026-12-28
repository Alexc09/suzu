import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/logic/memory_facts.dart';
import 'package:music_player/data/logic/memory_periods.dart';

void main() {
  MemoryPlay play(int songId, DateTime at, {int playedMs = 200000, bool isCounted = true}) =>
      (songId: songId, startedAt: at, playedMs: playedMs, isCounted: isCounted);

  test('months and weeks have their calendar days, also over summer time and a year end', () {
    for (var month = 1; month <= 12; month++) {
      final period = MemoryPeriod.monthOf(DateTime(2028, month, 15, 12));
      expect(period.dayCount, DateTime.utc(2028, month + 1, 0).day);
      expect(period.contains(DateTime(2028, month, period.dayCount, 23, 59)), isTrue);
      expect(period.contains(period.end), isFalse);
      expect(MemoryPeriod.monthOf(period.end).previous, period);
    }
    final week = MemoryPeriod.weekOf(DateTime(2027, 1, 3, 23));
    expect(week.firstDay, DateTime(2026, 12, 28));
    expect(week.lastDay, DateTime(2027, 1, 3));
    for (var day = 0; day < 366; day++) {
      final at = DateTime(2026, 1, 1 + day, 12);
      expect(MemoryPeriod.weekOf(at).contains(at), isTrue);
      expect(MemoryPeriod.weekOf(at).firstDay.weekday, DateTime.monday);
    }
  });

  test('how long Suzu has plays', () {
    MemoryAge age(DateTime first, DateTime now) => memoryAgeOf(firstPlayAt: first, now: now);
    expect(memoryAgeOf(firstPlayAt: null, now: DateTime(2026)), MemoryAge.noPlays);
    final first = DateTime(2026, 11, 23, 20);
    expect(age(first, DateTime(2026, 12, 22, 23)), MemoryAge.underAMonth);
    expect(age(first, DateTime(2026, 12, 23, 1)), MemoryAge.months);
    expect(age(first, DateTime(2027, 11, 22, 23)), MemoryAge.months);
    expect(age(first, DateTime(2027, 11, 23, 1)), MemoryAge.overAYear);
    // A shorter next month ends on its last day.
    expect(age(DateTime(2027, 1, 31), DateTime(2027, 2, 27)), MemoryAge.underAMonth);
    expect(age(DateTime(2027, 1, 31), DateTime(2027, 2, 28)), MemoryAge.months);
  });

  test('a year ago, also on 29 February', () {
    expect(dayAYearAgo(DateTime(2026, 12, 6, 15)), DateTime(2025, 12, 6));
    expect(dayAYearAgo(DateTime(2027, 1, 1)), DateTime(2026));
    expect(dayAYearAgo(DateTime(2028, 2, 29, 9)), DateTime(2027, 2, 28));
  });

  test('periods go back to the first play, newest first', () {
    final periods = memoryPeriodsBetween(
      MemorySpan.month,
      firstPlayAt: DateTime(2025, 11, 30, 23, 59),
      now: DateTime(2026, 1, 1),
    );
    expect(
      [for (final p in periods) p.firstDay],
      [DateTime(2026), DateTime(2025, 12), DateTime(2025, 11)],
    );
  });

  test('ties: the lowest song id, and the earliest day', () {
    expect(mostPlayedOf([play(9, DateTime(2026)), play(4, DateTime(2026))]), (
      songId: 4,
      playCount: 1,
    ));
    expect(mostPlayedOf([play(4, DateTime(2026), isCounted: false)]), isNull);
    final plays = [
      for (final (songId, day) in [(4, 9), (4, 9), (9, 2), (9, 2), (7, 2), (7, 2), (4, 20)])
        play(songId, DateTime(2026, 11, day, 12)),
    ];
    expect(
      mostRepeatedOf(plays),
      RepeatedSong(songId: 7, day: DateTime(2026, 11, 2), playCount: 2),
    );
    expect(mostRepeatedOf([play(1, DateTime(2026)), play(2, DateTime(2026))]), isNull);
  });

  test('listening time counts skips, and a song over midnight goes to both months', () {
    final plays = [
      play(1, DateTime(2026, 10, 31, 23, 59), playedMs: 180000),
      play(1, DateTime(2026, 11, 9), playedMs: 5000, isCounted: false),
    ];
    expect(listeningMsIn(MemoryPeriod.monthOf(DateTime(2026, 11)), plays), 125000);
    expect(listeningMsIn(MemoryPeriod.monthOf(DateTime(2026, 10)), plays), 60000);
  });
}
