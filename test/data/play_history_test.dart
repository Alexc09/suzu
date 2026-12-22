import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/play_history_repository.dart';
import 'package:music_player/platform/models.dart';

import 'test_kit.dart';

void main() {
  late AppDatabase db;
  late FixedClock clock;
  late List<int> songIds;
  late PlayHistoryRepository history;

  setUp(() async {
    db = inMemoryDatabase();
    clock = FixedClock(DateTime(2026, 3, 29, 12));
    songIds = await seedSongs(db, [
      scannedSong(1, artist: 'Made-up Band'),
      scannedSong(2, artist: 'Made-up Band'),
      scannedSong(3, artist: 'Solo Singer'),
      // A short jingle: half of it (20 s) counts as a play.
      scannedSong(4, artist: '', durationMs: 40000),
    ]);
    history = PlayHistoryRepository(db, clock.asClock, const PlayTuning());
  });
  tearDown(() => db.close());

  FinishedPlay finished(
    String key,
    int songId,
    DateTime startedAt, {
    int playedMs = seedPlayedMs,
    SongPlayOutcome outcome = SongPlayOutcome.completed,
  }) => FinishedPlay(
    playKey: key,
    songId: songId,
    startedAt: startedAt,
    playedMs: playedMs,
    outcome: outcome,
  );

  group('saving plays from the playback service', () {
    test('a play handed over twice is saved once', () async {
      final play = finished('k1', songIds[0], DateTime(2026, 3, 29, 9));
      await history.savePlays([play]);
      await history.savePlays([play, finished('k2', songIds[1], DateTime(2026, 3, 29, 10))]);
      final rows = await db.select(db.playEvents).get();
      expect(rows.map((row) => row.playKey), unorderedEquals(['k1', 'k2']));
      expect(rows.firstWhere((row) => row.playKey == 'k1').startedAt, DateTime(2026, 3, 29, 9));
    });

    test('a song no longer in the library is left out, the others are saved', () async {
      await history.savePlays([
        finished('gone', 9999, DateTime(2026, 3, 29, 9)),
        finished('k3', songIds[2], DateTime(2026, 3, 29, 9), outcome: SongPlayOutcome.skipped),
      ]);
      final rows = await db.select(db.playEvents).get();
      expect(rows.single.songId, songIds[2]);
      expect(rows.single.outcome, PlayOutcome.skipped);
    });
  });

  group('the play rule', () {
    test('a song skipped after a few seconds is not recently played', () async {
      await history.savePlays([
        finished('a', songIds[0], DateTime(2026, 3, 29, 9)),
        finished('b', songIds[1], DateTime(2026, 3, 29, 10), playedMs: 29999),
        finished('c', songIds[3], DateTime(2026, 3, 29, 11), playedMs: 20000),
      ]);
      expect(await history.recentlyPlayedSongIds(10), [songIds[3], songIds[0]]);
      expect(await history.lastPlayedSongIds(10), [songIds[3], songIds[0]]);
    });

    test('a stricter rule in tuning re-counts past plays', () async {
      await history.savePlays([
        finished('a', songIds[0], DateTime(2026, 3, 29, 9), playedMs: 40000),
      ]);
      final strict = PlayHistoryRepository(
        db,
        clock.asClock,
        const PlayTuning(countMinSeconds: 60, countMinPercent: 50),
      );
      expect(await history.recentlyPlayedSongIds(10), [songIds[0]]);
      expect(await strict.recentlyPlayedSongIds(10), isEmpty);
    });
  });

  group('Stats › Listening', () {
    Future<ListeningStats> stats() =>
        history.listeningStats(weekCount: 4, songCount: 5, artistCount: 4);

    test('with no plays it is empty, with four zero weeks', () async {
      final empty = await stats();
      expect(empty.hasPlays, isFalse);
      expect(empty.table.msPerWeek, [0, 0, 0, 0]);
      expect(empty.table.totalMs, 0);
      expect(empty.topArtistSongId, isNull);
    });

    test('time per week counts every second played, skips too; older plays are left out', () async {
      final now = clock.now;
      await history.savePlays([
        finished('w0', songIds[0], now.subtract(const Duration(days: 1)), playedMs: 60000),
        finished('w0-skip', songIds[1], now.subtract(const Duration(days: 2)), playedMs: 5000),
        finished('w1', songIds[0], now.subtract(const Duration(days: 8)), playedMs: 120000),
        finished('w3', songIds[2], now.subtract(const Duration(days: 27)), playedMs: 30000),
        finished('too-old', songIds[2], now.subtract(const Duration(days: 29)), playedMs: 999000),
      ]);
      final listening = await stats();
      expect(listening.table.msPerWeek, [30000, 0, 120000, 65000]);
      expect(listening.table.totalMs, 215000);
    });

    test('a tag that only says "Unknown Artist" is not a top artist', () async {
      final ids = await seedSongs(db, [scannedSong(90, artist: 'Unknown Artist')]);
      await history.savePlays([
        finished('u', ids.single, clock.now.subtract(const Duration(days: 1))),
      ]);
      expect((await stats()).topArtists, isEmpty);
    });

    test('most played songs and top artists count plays by the rule', () async {
      final now = clock.now;
      DateTime daysAgo(int days) => now.subtract(Duration(days: days));
      await history.savePlays([
        finished('1a', songIds[0], daysAgo(1)),
        finished('1b', songIds[0], daysAgo(2)),
        finished('2a', songIds[1], daysAgo(3)),
        finished('3a', songIds[2], daysAgo(4)),
        finished('3-short', songIds[2], daysAgo(5), playedMs: 3000),
        finished('4a', songIds[3], daysAgo(6), playedMs: 20000),
        finished('old', songIds[2], daysAgo(40)),
      ]);
      final listening = await stats();
      expect(listening.hasPlays, isTrue);
      expect(listening.mostPlayed, [
        SongPlayCount(songIds[0], 2),
        SongPlayCount(songIds[1], 1),
        SongPlayCount(songIds[2], 1),
        SongPlayCount(songIds[3], 1),
      ]);
      // The song with no artist is left out of Top artists.
      expect(listening.topArtists, const [
        ArtistPlayCount('Made-up Band', 3),
        ArtistPlayCount('Solo Singer', 1),
      ]);
      expect(listening.topArtistSongId, songIds[0], reason: 'the artist\'s most played song');
    });

    test('spaces around an artist\'s name do not make another artist', () async {
      final ids = await seedSongs(db, [
        scannedSong(11, artist: 'Mira'),
        scannedSong(12, artist: ' Mira '),
        scannedSong(13, artist: 'Oto'),
        scannedSong(14, artist: 'Miranda'),
      ]);
      var key = 0;
      Future<void> play(int songId, int times) => history.savePlays([
        for (var i = 0; i < times; i++)
          finished('${key++}', songId, clock.now.subtract(Duration(hours: key))),
      ]);
      await play(ids[0], 2);
      await play(ids[1], 3);
      await play(ids[2], 4);
      await play(ids[3], 4);
      final listening = await stats();
      expect(listening.topArtists, const [
        ArtistPlayCount('Mira', 5),
        ArtistPlayCount('Miranda', 4),
        ArtistPlayCount('Oto', 4),
      ]);
      expect(listening.topArtistSongId, ids[1]);
    });
  });

  test('a song of unknown length counts as played after 30 s, not at once', () async {
    // Android gives no length for some files: the scan saves 0.
    final ids = await seedSongs(db, [
      scannedSong(21, durationMs: 0),
      scannedSong(22, durationMs: 0),
    ]);
    await history.savePlays([
      finished('a', ids[0], clock.now, playedMs: 0, outcome: SongPlayOutcome.skipped),
      finished('b', ids[1], clock.now, playedMs: 30000),
    ]);
    expect(await db.playEventQueries.recentlyPlayedSongIds(const PlayTuning(), 10), [ids[1]]);
  });
}
