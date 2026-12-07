import 'dart:math';
import 'package:drift/drift.dart' show Value;

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/repositories/play_history_repository.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';

import 'test_kit.dart';

void main() {
  late AppDatabase db;
  late FixedClock clock;
  late List<int> ids;

  setUp(() async {
    db = inMemoryDatabase();
    clock = FixedClock(DateTime(2026, 3, 15, 12));
    ids = await seedSongs(db, [
      for (var i = 1; i <= 5; i++) scannedSong(i, durationMs: i * 1000),
    ]);
  });
  tearDown(() => db.close());

  group('slim song queries', () {
    test('the list has present songs with the row columns, live', () async {
      final repo = LibraryRepository(db, clock.asClock);
      await markMissing(db, [ids[4]]);
      final lists = repo.watchLibrarySongs();
      final first = await lists.first;
      expect([for (final s in first) s.id], ids.take(4));
      expect(
          first.first,
          LibrarySong(
            id: ids[0],
            mediaStoreId: 1,
            title: 'Song 1',
            artist: 'Artist A',
            album: 'Album A',
            relativePath: 'Music/Test/',
            durationMs: 1000,
            dateAddedSec: 1700000000,
          ));
      final later = expectLater(
          lists.map((songs) => songs.length), emitsThrough(5));
      await (db.update(db.songs)..where((s) => s.id.equals(ids[4])))
          .write(const SongsCompanion(isMissing: Value(false)));
      await later;
    });

    test('songs by ids keep the given order and repeats, skip missing',
        () async {
      final repo = LibraryRepository(db, clock.asClock);
      await markMissing(db, [ids[1]]);
      final songs =
          await repo.librarySongsByIds([ids[3], ids[0], ids[1], 999, ids[3]]);
      expect([for (final s in songs) s.id], [ids[3], ids[0], ids[3]]);
      expect(await repo.librarySongsByIds(const []), isEmpty);
    });
  });

  group('playlists', () {
    late PlaylistRepository repo;
    setUp(() => repo = PlaylistRepository(db, clock.asClock));

    test('playlists holding any of the songs update live', () async {
      final a = await repo.create('A');
      final b = await repo.create('B');
      await repo.addSongs(a, [ids[0]]);
      final holding = repo.watchPlaylistsHoldingAny([ids[0], ids[1]]);
      expect(await holding.first, {
        a: {ids[0]},
      });
      final later = expectLater(holding, emitsThrough({
          a: {ids[0]},
          b: {ids[0]},
        }));
      await repo.addSongs(b, [ids[0], ids[0]]);
      await later;
    });

    test('all entries with playlist names: by name, then position', () async {
      final b = await repo.create('b list');
      final a = await repo.create('A list');
      await repo.create('Empty');
      await repo.addSongs(b, [ids[2], ids[0]]);
      await repo.addSongs(a, [ids[1]]);
      final entries = await repo.allEntriesWithPlaylistNames();
      expect([for (final e in entries) (e.playlistName, e.songId)], [
        ('A list', ids[1]),
        ('b list', ids[2]),
        ('b list', ids[0]),
      ]);
      expect((await repo.playlistById(a))!.name, 'A list');
    });

    test('summaries carry total length and the first 2 different songs',
        () async {
      final a = await repo.create('A');
      final b = await repo.create('B');
      await repo.create('C');
      await repo.addSongs(a, [ids[2], ids[2], ids[0], ids[1]]);
      await repo.addSongs(b, [ids[4]]);
      final byName = {
        for (final s in await repo.watchPlaylists().first) s.playlist.name: s,
      };
      expect(byName['A']!.songCount, 4);
      expect(byName['A']!.totalDurationMs, 3000 + 3000 + 1000 + 2000);
      expect(byName['A']!.coverSongIds, [ids[2], ids[0]]);
      expect(byName['B']!.coverSongIds, [ids[4]]);
      expect(byName['C']!.totalDurationMs, 0);
      expect(byName['C']!.coverSongIds, isEmpty);
    });
  });

  group('play history and Row 1', () {
    test('recently played is live', () async {
      final history = PlayHistoryRepository(db, clock.asClock, const PlayTuning());
      final recent = history.watchRecentlyPlayedSongIds(3);
      expect(await recent.first, isEmpty);
      final later = expectLater(recent, emitsThrough([ids[1], ids[0]]));
      await seedPlay(db, ids[0], DateTime(2026, 3, 15, 9));
      await seedPlay(db, ids[1], DateTime(2026, 3, 15, 10));
      await later;
    });

    test('Row 1 song: newest played present song with sound tags', () async {
      final container = dataTestContainer(db, clock: clock.asClock);
      addTearDown(container.dispose);
      final sound = container.read(soundRepositoryProvider);
      expect(await sound.newestPlayedSongWithSoundTags(), isNull);

      final random = Random(1);
      for (final id in [ids[0], ids[2], ids[3]]) {
        await seedAnalysis(db, id, embedding: axisEmbedding(0, random));
      }
      await seedPlay(db, ids[0], DateTime(2026, 3, 15, 8));
      await seedPlay(db, ids[2], DateTime(2026, 3, 15, 9));
      await seedPlay(db, ids[3], DateTime(2026, 3, 15, 10));
      await seedPlay(db, ids[1], DateTime(2026, 3, 15, 11)); // No tags.
      await markMissing(db, [ids[3]]);
      expect(await sound.newestPlayedSongWithSoundTags(), ids[2]);
    });
  });

  test('settings and the analysis flag have safe defaults', () async {
    final container = dataTestContainer(db);
    addTearDown(container.dispose);
    expect(container.read(sharedSettingsStoreProvider),
        isA<InMemorySettingsStore>());
    await container.read(homeRowsStoreProvider).setCollapsed('x', isCollapsed: true);
    expect(await container.read(homeRowsStoreProvider).collapsedRows(), {'x'});
    // Riverpod 3 pauses a provider nobody listens to.
    container.listen(analysisProgressProvider, (_, _) {});
    expect(
      await container.read(analysisProgressProvider.future),
      AnalysisProgress.done,
    );
    expect(container.read(isAnalysisRunningProvider), isFalse);
  });
}
