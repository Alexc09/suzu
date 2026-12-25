import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/favourites_repository.dart';
import 'package:music_player/data/repositories/play_history_repository.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';

import 'test_kit.dart';

void main() {
  late AppDatabase db;
  late FixedClock clock;
  late List<int> songIds;

  setUp(() async {
    db = inMemoryDatabase();
    clock = FixedClock(DateTime(2026, 3, 15, 12));
    songIds = await seedSongs(db, [for (var i = 1; i <= 4; i++) scannedSong(i)]);
  });
  tearDown(() => db.close());

  group('playlists', () {
    late PlaylistRepository repo;
    setUp(() => repo = PlaylistRepository(db, clock.asClock));

    Future<List<int>> songOrder(int playlistId) async => [
      for (final e in await repo.entries(playlistId)) e.songId,
    ];

    test('create, add, reorder, remove, rename, delete', () async {
      final id = await repo.create('  Road trip ');
      await repo.addSongs(id, [songIds[0], songIds[1], songIds[2]]);
      expect(await songOrder(id), [songIds[0], songIds[1], songIds[2]]);

      await repo.moveEntry(id, 0, 2);
      expect(await songOrder(id), [songIds[1], songIds[2], songIds[0]]);

      final middle = (await repo.entries(id))[1];
      await repo.removeEntry(id, middle.id);
      expect(await songOrder(id), [songIds[1], songIds[0]]);
      expect([for (final e in await repo.entries(id)) e.position], [0, 1]);

      await repo.rename(id, 'Drive');
      final summaries = await repo.watchPlaylists().first;
      expect(summaries.single.playlist.name, 'Drive');
      expect(summaries.single.songCount, 2);

      await repo.delete(id);
      expect(await repo.watchPlaylists().first, isEmpty);
      expect(await repo.entries(id), isEmpty);
    });

    test('Undo of a rename: the old name is back, never over a later change', () async {
      Future<List<String>> names() async => [
        for (final s in await repo.watchPlaylists().first) s.playlist.name,
      ];
      Future<bool> undo(int id) => repo.undoRename(id, oldName: 'Road trip', newName: 'Drive');

      final id = await repo.create('Road trip');
      await repo.rename(id, 'Drive');
      expect(await undo(id), isTrue);
      expect(await names(), ['Road trip']);

      await repo.rename(id, 'Drive');
      await repo.rename(id, 'Evening walk');
      expect(await undo(id), isTrue);
      expect(await names(), ['Evening walk']);

      await repo.rename(id, 'Drive');
      final other = await repo.create('ROAD TRIP');
      expect(await undo(id), isFalse);
      expect(await names(), ['Drive', 'ROAD TRIP']);

      await repo.delete(other);
      await db
          .into(db.smartPlaylists)
          .insert(
            SmartPlaylistsCompanion.insert(
              name: 'Road trip',
              rulesJson: '[]',
              createdAt: clock.now,
              updatedAt: clock.now,
            ),
          );
      expect(await undo(id), isFalse);
      expect(await names(), ['Drive']);

      await repo.delete(id);
      expect(await undo(id), isTrue);
      expect(await names(), isEmpty);
    });

    test('a song can be added twice; empty names are refused', () async {
      final id = await repo.create('Twice');
      await repo.addSongs(id, [songIds[0]]);
      await repo.addSongs(id, [songIds[0]]);
      expect(await songOrder(id), [songIds[0], songIds[0]]);
      expect(() => repo.create('   '), throwsArgumentError);
    });

    test('summaries count songs per playlist in one list', () async {
      final a = await repo.create('A');
      await repo.create('B');
      await repo.addSongs(a, [songIds[0], songIds[1]]);
      final counts = {
        for (final s in await repo.watchPlaylists().first) s.playlist.name: s.songCount,
      };
      expect(counts, {'A': 2, 'B': 0});
    });
  });

  group('play history', () {
    late PlayHistoryRepository repo;
    setUp(() => repo = PlayHistoryRepository(db, clock.asClock, const PlayTuning()));

    Future<void> play(int songId, DateTime at, [PlayOutcome outcome = PlayOutcome.completed]) =>
        repo.recordPlay(songId: songId, playedMs: 60000, outcome: outcome, startedAt: at);

    test('recently played lists each song once, newest first', () async {
      await play(songIds[0], DateTime(2026, 3, 10));
      await play(songIds[1], DateTime(2026, 3, 11));
      await play(songIds[0], DateTime(2026, 3, 12));
      expect(await repo.recentlyPlayedSongIds(10), [songIds[0], songIds[1]]);
      expect(await repo.lastPlayedSongIds(10), [songIds[0], songIds[1], songIds[0]]);
    });

    test('most played this month counts plays by the play rule since the 1st', () async {
      await play(songIds[0], DateTime(2026, 2, 28, 23)); // last month
      await play(songIds[0], DateTime(2026, 2, 27));
      await play(songIds[1], DateTime(2026, 3, 1));
      await play(songIds[1], DateTime(2026, 3, 2));
      await play(songIds[2], DateTime(2026, 3, 3));
      // Skipped after a minute: still a play (30 s or more).
      await play(songIds[2], DateTime(2026, 3, 4), PlayOutcome.skipped);
      await play(songIds[3], DateTime(2026, 3, 5));
      // Skipped after 5 s: not a play.
      await repo.recordPlay(
        songId: songIds[3],
        playedMs: 5000,
        outcome: PlayOutcome.skipped,
        startedAt: DateTime(2026, 3, 6),
      );

      expect(await repo.mostPlayedThisMonth(10), [
        SongPlayCount(songIds[1], 2),
        SongPlayCount(songIds[2], 2),
        SongPlayCount(songIds[3], 1),
      ]);
    });

    test('start time defaults to now minus the played time', () async {
      await repo.recordPlay(songId: songIds[0], playedMs: 60000, outcome: PlayOutcome.completed);
      final event = await db.select(db.playEvents).getSingle();
      expect(event.startedAt, DateTime(2026, 3, 15, 11, 59));
    });
  });

  group('favourites and ratings', () {
    late FavouritesRepository repo;
    setUp(() => repo = FavouritesRepository(db, clock.asClock));

    test('add twice keeps one, newest first, remove works', () async {
      await repo.addFavourite(songIds[0]);
      clock.now = clock.now.add(const Duration(minutes: 1));
      await repo.addFavourite(songIds[1]);
      await repo.addFavourite(songIds[0]);
      expect(await repo.watchFavouriteSongIds().first, [songIds[1], songIds[0]]);
      await repo.removeFavourite(songIds[1]);
      expect(await repo.isFavourite(songIds[1]), isFalse);
      expect(await repo.isFavourite(songIds[0]), isTrue);
    });

    test('ratings are 1 to 5 and can be changed or cleared', () async {
      await repo.setRating(songIds[0], 4);
      await repo.setRating(songIds[0], 5);
      expect(await repo.ratingFor(songIds[0]), 5);
      await repo.clearRating(songIds[0]);
      expect(await repo.ratingFor(songIds[0]), isNull);
      expect(() => repo.setRating(songIds[0], 6), throwsArgumentError);
      expect(() => repo.setRating(songIds[0], 0), throwsArgumentError);
    });
  });
}
