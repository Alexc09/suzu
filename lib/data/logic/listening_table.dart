import 'dart:math' as math;

/// One stretch of listening: when it began and how long the song really played.
typedef ListeningSpan = ({DateTime startedAt, int playedMs});

/// Time listened per day and hour, the one table behind every Listening chart on Your stats.
///
/// The app saves one record per played song: when it first started and the time really played.
/// Each record is split at every full hour as if the song played without a pause, because the
/// pauses are not saved: a song started at 9:50, paused, and finished at 14:00 counts from 9:50.
class ListeningTable {
  ListeningTable._(this.firstDay, this._msByDayAndHour);

  /// The [dayCount] days up to and including the day of [now], in the phone's time zone.
  factory ListeningTable.of(
    Iterable<ListeningSpan> spans, {
    required DateTime now,
    required int dayCount,
  }) {
    final firstDay = firstDayOf(now, dayCount);
    final cells = [for (var i = 0; i < dayCount; i++) List.filled(Duration.hoursPerDay, 0)];
    for (final span in spans) {
      var at = span.startedAt.toLocal();
      var leftMs = span.playedMs;
      while (leftMs > 0) {
        final msInHour = math.min(leftMs, _msToNextHour(at));
        final day = _daysBetween(firstDay, at);
        if (day >= 0 && day < dayCount) cells[day][at.hour] += msInHour;
        leftMs -= msInHour;
        at = at.add(Duration(milliseconds: msInHour));
      }
    }
    return ListeningTable._(firstDay, cells);
  }

  static DateTime firstDayOf(DateTime now, int dayCount) {
    final today = now.toLocal();
    return DateTime(today.year, today.month, today.day - (dayCount - 1));
  }

  static int _msToNextHour(DateTime at) =>
      Duration.millisecondsPerHour -
      at.minute * Duration.millisecondsPerMinute -
      at.second * Duration.millisecondsPerSecond -
      at.millisecond;

  /// Calendar days, so a 23 or 25 hour day (clocks going forward or back) counts as one.
  static int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  final DateTime firstDay;
  final List<List<int>> _msByDayAndHour;

  int get dayCount => _msByDayAndHour.length;

  DateTime dayAt(int index) => DateTime(firstDay.year, firstDay.month, firstDay.day + index);

  /// The last [count] days only.
  ListeningTable lastDays(int count) =>
      ListeningTable._(dayAt(dayCount - count), _msByDayAndHour.sublist(dayCount - count));

  /// Per day, oldest first.
  late final List<int> msPerDay = [for (final hours in _msByDayAndHour) _sum(hours)];

  /// Per 7 days, oldest first; the last one ends today.
  late final List<int> msPerWeek = [
    for (var i = 0; i < dayCount; i += DateTime.daysPerWeek)
      _sum(msPerDay.sublist(i, math.min(i + DateTime.daysPerWeek, dayCount))),
  ];

  /// Per hour of the day, 0 to 23.
  late final List<int> msPerHour = [
    for (var hour = 0; hour < Duration.hoursPerDay; hour++)
      _sum([for (final day in _msByDayAndHour) day[hour]]),
  ];

  /// Per weekday, Monday first.
  late final List<int> msPerWeekday = () {
    final result = List.filled(DateTime.daysPerWeek, 0);
    for (var i = 0; i < dayCount; i++) {
      result[dayAt(i).weekday - DateTime.monday] += msPerDay[i];
    }
    return result;
  }();

  late final int totalMs = _sum(msPerDay);

  static int _sum(List<int> values) => values.fold(0, (sum, value) => sum + value);
}
