import 'dart:math';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';

import 'test_kit.dart';

/// Keeps the last SELECT, so a test can ask SQLite how it would run it.
class _LastSelect extends QueryInterceptor {
  late String sql;
  late List<Object?> args;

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
  final since = DateTime(2026, 3);
  final last = _LastSelect();
  late AppDatabase db;

  /// (song id, artist, isMissing) and the plays, for a count by hand.
  late List<int> songIds;
  late List<(int songId, DateTime startedAt, int playedMs)> plays;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory().interceptWith(last));
    songIds = await seedSongs(db, [
      for (var i = 1; i <= 12; i++) scannedSong(i, artist: i.isEven ? 'Made-up Band' : ' Solo '),
    ]);
    await (db.update(
      db.songs,
    )..where((s) => s.id.equals(songIds[3]))).write(const SongsCompanion(isMissing: Value(true)));
    final random = Random(7);
    plays = [
      // One exactly at the start, one just before it.
      (songIds[0], since, 200000),
      (songIds[0], since.subtract(const Duration(seconds: 1)), 200000),
      for (var i = 0; i < 300; i++)
        (
          songIds[random.nextInt(songIds.length)],
          since.add(Duration(hours: random.nextInt(2000) - 1000)),
          // Some are too short to count.
          random.nextInt(4) == 0 ? 1000 : 200000,
        ),
    ];
    await db.batch(
      (b) => b.insertAll(db.playEvents, [
        for (final (index, (songId, startedAt, playedMs)) in plays.indexed)
          PlayEventsCompanion.insert(
            playKey: Value('$index'),
            songId: songId,
            startedAt: startedAt,
            playedMs: playedMs,
            outcome: PlayOutcome.completed,
          ),
      ]),
    );
  });
  tearDown(() => db.close());

  List<(int, int)> countedByHand(Iterable<int> among) {
    final counts = <int, int>{};
    for (final (songId, startedAt, playedMs) in plays) {
      if (songId == songIds[3] || playedMs < 30000 || startedAt.isBefore(since)) continue;
      if (among.contains(songId)) counts[songId] = (counts[songId] ?? 0) + 1;
    }
    return [for (final MapEntry(:key, :value) in counts.entries) (key, value)]
      ..sort((a, b) => a.$2 != b.$2 ? b.$2 - a.$2 : a.$1 - b.$1);
  }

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

  test('plays per song since a day: same songs, counts and order as counted by hand', () async {
    final found = await db.playEventQueries.playCountsSince(rule, since, 100);
    expect([for (final c in found) (c.songId, c.playCount)], countedByHand(songIds));
    expect(
      await plan(),
      contains('play_events_started'),
      reason: 'reads only the plays since then',
    );
  });

  test('the most played song of an artist since a day', () async {
    final band = [
      for (final (i, id) in songIds.indexed)
        if ((i + 1).isEven) id,
    ];
    expect(
      await db.playEventQueries.topSongIdOfArtist(rule, 'Made-up Band', since),
      countedByHand(band).first.$1,
    );
    expect(await plan(), contains('play_events_started'));
  });
}
