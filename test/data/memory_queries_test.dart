import 'dart:math';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/memory_facts.dart';
import 'package:music_player/data/logic/memory_periods.dart';

/// Keeps the last SELECT, so a test can ask SQLite how it would run it.
class _LastSelect extends QueryInterceptor {
  String sql = '';
  List<Object?> args = const [];

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    if (!statement.startsWith('EXPLAIN')) {
      sql = statement;
      this.args = args;
    }
    return super.runSelect(executor, statement, args);
  }
}

void main() {
  const rule = PlayTuning();
  const songCount = 20000;
  const playCount = 50000;
  final earliest = DateTime(2025);
  final now = DateTime(2026, 12, 6, 15);
  final last = _LastSelect();
  late AppDatabase db;
  final plays = <(int songId, DateTime startedAt, int playedMs)>[];

  setUpAll(() async {
    db = AppDatabase(NativeDatabase.memory().interceptWith(last));
    await db.batch(
      (batch) => batch.insertAll(db.songs, [
        for (var i = 1; i <= songCount; i++)
          SongsCompanion.insert(
            id: Value(i),
            mediaStoreId: i,
            path: '/m/$i.mp3',
            relativePath: 'm/',
            fileName: '$i.mp3',
            title: 'Song $i',
            artist: 'Artist',
            album: 'Album',
            albumArtist: 'Artist',
            albumId: 1,
            durationMs: 200000,
            sizeBytes: 1,
            mimeType: 'audio/mpeg',
            dateAddedSec: 1,
            dateModifiedSec: 1,
            isMissing: Value(i % 50 == 0),
          ),
      ]),
    );
    final random = Random(7);
    final minutes = now.difference(DateTime(2025, 10, 14)).inMinutes;
    for (var i = 0; i < playCount; i++) {
      // Few songs get most of the plays, as in real listening.
      final songId = 1 + (songCount * pow(random.nextDouble(), 4)).floor();
      final at = now.subtract(Duration(minutes: random.nextInt(minutes)));
      plays.add((songId, at, random.nextInt(4) == 0 ? 1000 : 200000));
    }
    await db.batch(
      (batch) => batch.insertAll(db.playEvents, [
        for (final (songId, at, playedMs) in plays)
          PlayEventsCompanion.insert(
            songId: songId,
            startedAt: at,
            playedMs: playedMs,
            outcome: PlayOutcome.completed,
          ),
      ]),
    );
  });
  tearDownAll(() => db.close());

  Future<String> plan() async => [
    for (final row
        in await db
            .customSelect(
              'EXPLAIN QUERY PLAN ${last.sql}',
              variables: [for (final arg in last.args) Variable(arg)],
            )
            .get())
      row.data['detail'],
  ].join('\n');

  /// Runs [query], prints its time and plan, and checks both.
  Future<T> measured<T>(String name, Future<T> Function() query) async {
    final watch = Stopwatch()..start();
    final result = await query();
    final ms = watch.elapsedMicroseconds / Duration.microsecondsPerMillisecond;
    final how = await plan();
    // Numbers for the hand-over; the limit is far above them.
    // ignore: avoid_print
    print('$name: ${ms.toStringAsFixed(1)} ms\n$how');
    expect(ms, lessThan(100), reason: name);
    expect(how, contains('play_events_started'), reason: name);
    expect(how, isNot(contains('SCAN play_events')), reason: name);
    return result;
  }

  bool isHere(int songId) => songId % 50 != 0;

  test('the first play and the months with plays', () async {
    final first = await measured(
      'first play',
      () => db.playEventQueries.firstPlayAt(rule, from: earliest, before: endOfToday(now)),
    );
    final counted = [
      for (final (_, at, playedMs) in plays)
        if (playedMs >= 30000) at,
    ]..sort();
    expect(first, counted.first);
    final months = [
      ...memoryPeriodsBetween(MemorySpan.month, firstPlayAt: first!, now: now),
      MemoryPeriod.monthOf(DateTime(2025, 8)),
    ];
    expect(months, hasLength(16));
    final has = await measured(
      'months with plays',
      () => db.playEventQueries.hasPlaysIn(rule, [
        for (final month in months) (start: month.start, end: month.end),
      ]),
    );
    expect(has, [for (final month in months) counted.any(month.contains)]);
    expect(has.last, isFalse);
  });

  test('the mark of the plays before a moment', () async {
    final mark = await measured(
      'mark of all plays',
      () => db.playEventQueries.watchPlaysMark(earliest, endOfToday(now)).first,
    );
    expect(mark, (count: playCount, lastId: playCount));
  });

  test('a month: same songs as counted by hand', () async {
    final month = MemoryPeriod.monthOf(DateTime(2026, 11, 20));
    final rows = await measured(
      'plays of a month',
      () => db.playEventQueries.playsBetween(rule, month.start, month.end),
    );
    final inMonth = plays.where((play) => month.contains(play.$2));
    expect(rows, hasLength(inMonth.length));
    final counts = <int, int>{};
    for (final (songId, _, playedMs) in inMonth) {
      if (playedMs >= 30000 && isHere(songId)) counts[songId] = (counts[songId] ?? 0) + 1;
    }
    final most = counts.values.reduce(max);
    final lowestId = [
      for (final MapEntry(:key, :value) in counts.entries)
        if (value == most) key,
    ].reduce(min);
    expect(mostPlayedOf(rows), (songId: lowestId, playCount: most));

    final firstHeard = await measured(
      'songs heard for the first time',
      () => db.playEventQueries.songIdsFirstPlayedBetween(
        rule,
        month.start,
        month.end,
        earliest: earliest,
      ),
    );
    final firstAt = <int, DateTime>{};
    for (final (songId, at, playedMs) in plays) {
      if (playedMs < 30000 || !isHere(songId)) continue;
      if (firstAt[songId]?.isAfter(at) ?? true) firstAt[songId] = at;
    }
    final expected =
        [
          for (final MapEntry(:key, :value) in firstAt.entries)
            if (month.contains(value)) key,
        ]..sort((a, b) {
          final byTime = firstAt[a]!.compareTo(firstAt[b]!);
          return byTime != 0 ? byTime : a - b;
        });
    expect(expected, isNotEmpty);
    expect(firstHeard, expected);
  });
}
