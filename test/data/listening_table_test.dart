import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/logic/listening_table.dart';

const int _minute = Duration.millisecondsPerMinute;

void main() {
  // Sunday 29 March 2026.
  final now = DateTime(2026, 3, 29, 12);

  ListeningTable table(List<ListeningSpan> spans) =>
      ListeningTable.of(spans, now: now, dayCount: 28);

  test('a play is split at every full hour', () {
    final result = table([(startedAt: DateTime(2026, 3, 28, 9, 50), playedMs: 75 * _minute)]);
    expect(result.msPerHour.sublist(9, 12), [10 * _minute, 60 * _minute, 5 * _minute]);
    expect(result.totalMs, 75 * _minute);
  });

  test('a play over midnight counts on both days', () {
    final result = table([(startedAt: DateTime(2026, 3, 27, 23, 58), playedMs: 5 * _minute)]);
    expect(result.msPerDay.sublist(25), [2 * _minute, 3 * _minute, 0]);
    expect(result.msPerWeekday.sublist(4), [2 * _minute, 3 * _minute, 0], reason: 'Fri, Sat, Sun');
  });

  test('the table ends today, and time before its first day is left out', () {
    final result = table([
      (startedAt: DateTime(2026, 3, 1, 23, 59), playedMs: 3 * _minute),
      (startedAt: DateTime(2026, 2, 20), playedMs: 3 * _minute),
      (startedAt: DateTime(2026, 3, 29, 11), playedMs: _minute),
    ]);
    expect(result.firstDay, DateTime(2026, 3, 2));
    expect(result.dayAt(27), DateTime(2026, 3, 29));
    expect(result.msPerDay.first, 2 * _minute);
    expect(result.msPerWeek, [2 * _minute, 0, 0, _minute]);
    expect(result.lastDays(7).totalMs, _minute);
  });
}
