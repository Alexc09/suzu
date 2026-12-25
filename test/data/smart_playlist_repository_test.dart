import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/logic/song_sort.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';
import 'package:music_player/data/smart_playlist_providers.dart';

import 'test_kit.dart';

/// Smart playlists against an in-memory database: saving, Undo, names, the rules' inputs
/// (key after fixes, ratings, all-time plays) and the live providers.
void main() {
  late AppDatabase db;
  late FixedClock clock;
  late SmartPlaylistRepository repo;

  const relaxed = SmartRule(field: SmartField.mood, op: SmartOp.isAny, values: ['relaxed']);
  const kim = SmartRule(field: SmartField.artist, op: SmartOp.isAny, values: ['Kim']);

  setUp(() {
    db = inMemoryDatabase();
    clock = FixedClock(DateTime(2026, 12, 6, 10));
    repo = SmartPlaylistRepository(
      db,
      clock.asClock,
      SongFactsRepository(db, const LabelTuning(), const SongTagTuning()),
      const PlayTuning(),
    );
  });
  tearDown(() => db.close());

  group('saving', () {
    test(
      'create, rename, update rules, update both; creation order; unfinished rules dropped',
      () async {
        final a = await repo.create('  Quiet focus ', [
          relaxed,
          const SmartRule(field: SmartField.language, op: SmartOp.isAny), // unfinished
        ]);
        clock.now = clock.now.add(const Duration(minutes: 1));
        final b = await repo.create('Kim', [kim]);
        expect([for (final p in await repo.all()) p.name], ['Quiet focus', 'Kim']);
        expect((await repo.byId(a))!.rules, [relaxed]);

        clock.now = clock.now.add(const Duration(minutes: 1));
        await repo.rename(a, 'Calm');
        await repo.updateRules(b, [relaxed, kim]);
        final renamed = (await repo.byId(a))!;
        expect(renamed.name, 'Calm');
        expect(renamed.updatedAt, clock.now);
        expect(renamed.createdAt, DateTime(2026, 12, 6, 10));
        expect((await repo.byId(b))!.rules, [relaxed, kim]);

        await repo.update(b, name: 'Both', rules: [kim]);
        expect((await repo.byId(b))!.name, 'Both');
        expect((await repo.byId(b))!.rules, [kim]);
        expect(() => repo.rename(99, 'x'), throwsStateError);
        expect(() => repo.create('  ', [kim]), throwsArgumentError);
      },
    );

    test('Undo of an edit: not when the old name is taken, nor after a delete', () async {
      final id = await repo.create('Calm', [relaxed]);
      final before = (await repo.byId(id))!;
      await repo.update(id, name: 'Quiet', rules: [kim]);
      expect(await repo.undoEdit(before), isTrue);
      expect((await repo.byId(id))!.name, 'Calm');
      expect((await repo.byId(id))!.rules, [relaxed]);
      expect((await repo.byId(id))!.updatedAt, before.updatedAt);

      await repo.update(id, name: 'Quiet', rules: [kim]);
      const byYear = SongSortChoice(SongSortKey.year, SortDirection.descending);
      await repo.saveSort(id, byYear);
      expect(await repo.undoEdit(before), isTrue);
      expect((await repo.byId(id))!.name, 'Calm');
      expect((await repo.byId(id))!.sort, byYear, reason: 'picked after the edit');

      await repo.update(id, name: 'Quiet', rules: [kim]);
      final other = await repo.create('calm', [kim]);
      expect(await repo.undoEdit(before), isFalse);
      expect([for (final p in await repo.all()) p.name], ['Quiet', 'calm']);

      await repo.delete(other);
      await repo.delete(id);
      expect(await repo.undoEdit(before), isTrue);
      expect(await repo.all(), isEmpty);
    });

    test('delete returns the playlist, and restore puts it back in its place (Undo)', () async {
      final a = await repo.create('A', [kim]);
      const byYear = SongSortChoice(SongSortKey.year, SortDirection.descending);
      clock.now = clock.now.add(const Duration(minutes: 1));
      await repo.saveSort(a, byYear);
      await repo.create('B', [relaxed]);
      final deleted = (await repo.delete(a))!;
      expect([for (final p in await repo.all()) p.name], ['B']);
      expect(await repo.delete(a), isNull);

      await repo.restore(deleted);
      expect(await repo.all(), [deleted, (await repo.all())[1]]);
      expect((await repo.all()).first, deleted);
      expect(deleted.sort, byYear);
      expect(deleted.updatedAt, deleted.createdAt, reason: 'sorting is not a change');
    });

    test('restore also undoes an edit (old name and rules come back)', () async {
      final id = await repo.create('Old', [kim]);
      final before = (await repo.byId(id))!;
      await repo.update(id, name: 'New', rules: [relaxed]);
      await repo.restore(before);
      expect(await repo.byId(id), before);
      expect(await repo.all(), hasLength(1));
    });
  });

  group('names are unique across normal and smart playlists', () {
    test(
      'a smart playlist name clashes with a normal playlist, any case and outer spaces',
      () async {
        await db.playlistQueries.insertPlaylist('Road Trip', clock.now);
        final smart = await repo.create('Quiet focus', [kim]);
        expect(await repo.checkName(' road trip '), (
          problem: AnyPlaylistNameProblem.taken,
          clashingName: 'Road Trip',
        ));
        expect(await repo.checkName('QUIET FOCUS'), (
          problem: AnyPlaylistNameProblem.taken,
          clashingName: 'Quiet focus',
        ));
        expect(await repo.checkName('quiet focus', exceptSmartPlaylistId: smart), (
          problem: null,
          clashingName: null,
        ));
        expect(await repo.checkName('Favourites', alsoTaken: ['Favourites']), (
          problem: AnyPlaylistNameProblem.taken,
          clashingName: 'Favourites',
        ));
        expect(await repo.checkName('  '), (
          problem: AnyPlaylistNameProblem.empty,
          clashingName: null,
        ));
      },
    );

    test('a normal playlist being renamed can be checked against smart names too', () async {
      final normal = await db.playlistQueries.insertPlaylist('Mine', clock.now);
      await repo.create('Calm', [kim]);
      expect(await repo.takenNames(exceptPlaylistId: normal), ['Calm']);
      expect(
        (await repo.checkName('calm', exceptPlaylistId: normal)).problem,
        AnyPlaylistNameProblem.taken,
      );
    });

    test('suggested names skip names taken by either kind', () async {
      String numbered(int n) => 'New smart playlist $n';
      expect(await repo.suggestName('New smart playlist', numbered), 'New smart playlist');
      await db.playlistQueries.insertPlaylist('new smart playlist', clock.now);
      await repo.create('New smart playlist 2', [kim]);
      expect(await repo.suggestName('New smart playlist', numbered), 'New smart playlist 3');
    });
  });

  group('what the rules look at', () {
    late List<int> ids;

    setUp(() async {
      ids = await seedSongs(db, [
        scannedSong(1, title: 'Bravo', artist: 'Kim'),
        scannedSong(2, title: 'Alpha'),
        scannedSong(3, title: 'Gone', artist: 'Kim'),
      ]);
      for (final id in ids) {
        await seedAnalysis(db, id, embedding: axisEmbedding(0, Random(1)), moodRelaxed: 0.9);
        await (db.update(db.songAnalysis)..where((a) => a.songId.equals(id))).write(
          const SongAnalysisCompanion(musicalKey: Value('C major')),
        );
      }
      await markMissing(db, [ids[2]]);
    });

    test('present songs by title; key after a fix; ratings, favourites, all-time plays', () async {
      await db
          .into(db.labelFixes)
          .insert(
            LabelFixesCompanion.insert(
              songId: Value(ids[0]),
              field: LabelField.key,
              action: LabelFixAction.set,
              value: const Value('G minor'),
              createdAt: clock.now,
            ),
          );
      await db.favouriteQueries.setRating(ids[0], 4, clock.now);
      await db.favouriteQueries.addFavourite(ids[1], clock.now);
      await seedPlay(db, ids[0], DateTime(2020));
      await seedPlay(db, ids[0], DateTime(2026, 12));
      await seedPlay(db, ids[1], DateTime(2026, 12), playedMs: 1000); // too short to count

      final library = await repo.loadLibrary();
      expect([for (final s in library.songs) s.title], ['Alpha', 'Bravo']);
      expect(library.factsBySongId[ids[0]]!.musicalKey, 'G minor');
      expect(library.factsBySongId[ids[1]]!.musicalKey, 'C major');
      expect(library.starsBySongId, {ids[0]: 4});
      expect(library.favouriteSongIds, {ids[1]});
      expect(library.playCountsBySongId, {ids[0]: 2});

      const gMinor = SmartRule(field: SmartField.key, op: SmartOp.isAny, values: ['G minor']);
      expect(songIdsMatchingSmartRules(const [gMinor], library), [ids[0]]);
      expect(
        songIdsMatchingSmartRules(const [kim], library),
        [ids[0]], // the missing song is left out
      );
    });

    test('the providers follow changes: a rating now, plays after the wait', () async {
      final container = dataTestContainer(db, clock: clock.asClock);
      addTearDown(container.dispose);
      final id = await container.read(smartPlaylistRepositoryProvider).create('Rated', [
        SmartRule(field: SmartField.rating, op: SmartOp.isAny, values: [SmartRating.rated.name]),
      ]);
      final subscription = container.listen(smartPlaylistSongsByIdProvider(id), (_, _) {});
      addTearDown(subscription.close);
      Future<List<int>?> songsNow() async =>
          (await container.read(smartPlaylistSongsByIdProvider(id).future))?.songIds;

      expect(await songsNow(), isEmpty);
      await db.favouriteQueries.setRating(ids[1], 5, clock.now);
      await pumpEventQueue();
      expect(await songsNow(), [ids[1]]);

      await container.read(smartPlaylistRepositoryProvider).delete(id);
      await pumpEventQueue();
      expect(await songsNow(), isNull);
    });

    test(
      'a Length playlist follows a song whose length changes, and one that gets a length',
      () async {
        final container = dataTestContainer(db, clock: clock.asClock);
        addTearDown(container.dispose);
        await (db.update(db.songs)..where((s) => s.id.equals(ids[0]))).write(
          const SongsCompanion(durationMs: Value(400000)),
        );
        await (db.update(
          db.songs,
        )..where((s) => s.id.equals(ids[1]))).write(const SongsCompanion(durationMs: Value(0)));
        final id = await container.read(smartPlaylistRepositoryProvider).create('Short', const [
          SmartRule(field: SmartField.length, op: SmartOp.shorterThan, number: 300),
        ]);
        final subscription = container.listen(smartPlaylistSongsByIdProvider(id), (_, _) {});
        addTearDown(subscription.close);
        Future<List<int>?> songsNow() async =>
            (await container.read(smartPlaylistSongsByIdProvider(id).future))?.songIds;
        expect(await songsNow(), isNot(anyOf(contains(ids[0]), contains(ids[1]))));

        await (db.update(db.songs)..where((s) => s.id.equals(ids[0]))).write(
          const SongsCompanion(durationMs: Value(120000)),
        );
        await pumpEventQueue();
        expect(await songsNow(), contains(ids[0]), reason: 'trimmed');
        await db.songQueries.fillInLengths({ids[1]: 200000});
        await pumpEventQueue();
        expect(await songsNow(), contains(ids[1]), reason: 'measured');
      },
    );

    test('"so far" while analysis runs and the playlist has an AI rule', () async {
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          isAnalysisRunningProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);
      final repository = container.read(smartPlaylistRepositoryProvider);
      await repository.create('Calm', [relaxed]);
      await repository.create('Kim', [kim]);
      final subscription = container.listen(smartPlaylistSongsProvider, (_, _) {});
      addTearDown(subscription.close);
      final all = await container.read(smartPlaylistSongsProvider.future);
      expect([for (final p in all) p.playlist.name], ['Calm', 'Kim']);
      expect(all[0].songIds, [ids[1], ids[0]]);
      expect(all[0].isSoFar, isTrue);
      expect(all[1].songIds, [ids[0]]);
      expect(all[1].isSoFar, isFalse);
    });
  });
}
