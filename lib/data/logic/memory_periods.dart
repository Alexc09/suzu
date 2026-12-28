import 'package:flutter/foundation.dart';

/// How long the pages of Memories are.
enum MemorySpan { week, month }

/// How long Suzu has plays. It decides what Memories shows.
enum MemoryAge { noPlays, underAMonth, months, overAYear }

/// One page of Memories: a calendar month, or a week from Monday, in the phone's time zone. A play
/// belongs to the page and the day it started on.
@immutable
class MemoryPeriod {
  const MemoryPeriod._(this.span, this.firstDay);

  factory MemoryPeriod.monthOf(DateTime time) {
    final local = time.toLocal();
    return MemoryPeriod._(MemorySpan.month, DateTime(local.year, local.month));
  }

  factory MemoryPeriod.weekOf(DateTime time) {
    final local = time.toLocal();
    return MemoryPeriod._(
      MemorySpan.week,
      DateTime(local.year, local.month, local.day - (local.weekday - DateTime.monday)),
    );
  }

  factory MemoryPeriod.of(MemorySpan span, DateTime time) => switch (span) {
    MemorySpan.week => MemoryPeriod.weekOf(time),
    MemorySpan.month => MemoryPeriod.monthOf(time),
  };

  final MemorySpan span;

  /// Where it starts: the first moment of its first day.
  DateTime get start => firstDay;
  final DateTime firstDay;

  /// The first moment after it. Counted in calendar days, so summer time does not move it.
  DateTime get end => switch (span) {
    MemorySpan.week => _dayAfter(firstDay, DateTime.daysPerWeek),
    MemorySpan.month => DateTime(firstDay.year, firstDay.month + 1),
  };

  DateTime get lastDay => _dayAfter(end, -1);

  int get dayCount => switch (span) {
    MemorySpan.week => DateTime.daysPerWeek,
    MemorySpan.month => lastDay.day,
  };

  MemoryPeriod get previous => MemoryPeriod.of(span, _dayAfter(firstDay, -1));

  bool contains(DateTime time) => !time.isBefore(start) && time.isBefore(end);

  @override
  bool operator ==(Object other) =>
      other is MemoryPeriod && other.span == span && other.firstDay == firstDay;

  @override
  int get hashCode => Object.hash(span, firstDay);

  @override
  String toString() => 'MemoryPeriod(${span.name}, $firstDay)';
}

DateTime _dayAfter(DateTime day, int count) => DateTime(day.year, day.month, day.day + count);

/// The first moment of the day after [now]: a play from later was saved with a wrong clock.
DateTime endOfToday(DateTime now) => _dayAfter(now.toLocal(), 1);

/// [firstPlayAt] is null when nothing counts as a play yet.
MemoryAge memoryAgeOf({required DateTime? firstPlayAt, required DateTime now}) {
  if (firstPlayAt == null) return MemoryAge.noPlays;
  final first = firstPlayAt.toLocal();
  final today = now.toLocal();
  bool isReached(int months) => !today.isBefore(_sameDayInMonth(first, first.month + months));
  if (isReached(DateTime.monthsPerYear)) return MemoryAge.overAYear;
  return isReached(1) ? MemoryAge.months : MemoryAge.underAMonth;
}

/// The day of [day]'s number in another month of its year (0 and below: earlier years; above 12:
/// later ones), or that month's last day when it is shorter.
DateTime _sameDayInMonth(DateTime day, int month) {
  final lastDay = DateTime(day.year, month + 1, 0).day;
  return DateTime(day.year, month, day.day < lastDay ? day.day : lastDay);
}

/// The first moment of the day a year before [now]; 28 February for 29 February.
DateTime dayAYearAgo(DateTime now) {
  final today = now.toLocal();
  return _sameDayInMonth(today, today.month - DateTime.monthsPerYear);
}

/// Every period from the one of [now] back to the one of [firstPlayAt], newest first. Those without
/// plays are in it too.
List<MemoryPeriod> memoryPeriodsBetween(
  MemorySpan span, {
  required DateTime firstPlayAt,
  required DateTime now,
}) {
  final periods = <MemoryPeriod>[];
  for (
    var period = MemoryPeriod.of(span, now);
    period.end.isAfter(firstPlayAt);
    period = period.previous
  ) {
    periods.add(period);
  }
  return periods;
}
