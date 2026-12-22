import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/features/library_scan/library_scan_state.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/features/player_bar/song_queue_items.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/providers.dart';

import '../data/test_kit.dart';
import '../features/library_scan/scan_test_kit.dart';

/// Another app changes song files that are in the queue, and Suzu scans.
void main() {
  late AppDatabase db;
  late ChangingLibraryService library;
  late FakePlayerService player;
  late ProviderContainer container;
  late List<int> ids;

  Future<void> scan() async {
    await container.read(libraryScanProvider.notifier).scan();
    expect(container.read(libraryScanProvider), isA<LibraryScanFinished>());
    await pumpEventQueue();
  }

  setUp(() async {
    db = inMemoryDatabase();
    library = ChangingLibraryService(
      songs: [for (var i = 1; i <= 5; i++) songRecord(i)],
      covers: {},
    );
    player = FakePlayerService();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(library),
        songRescueServiceProvider.overrideWithValue(FakeSongRescueService()),
        playerServiceProvider.overrideWithValue(player),
        ...featureActionOverrides(),
      ],
    );
    final repository = container.read(libraryRepositoryProvider);
    await repository.setPickedFolders([
      const PickedFolder(path: musicRoot, relativePath: 'Music/'),
    ]);
    container.read(playerControllerProvider);
    await scan();
    final rows = await db.select(db.songs).get()
      ..sort((a, b) => a.mediaStoreId.compareTo(b.mediaStoreId));
    ids = [for (final row in rows) row.id];
    // Song 5 is not in the queue.
    await player.setQueue([for (final row in rows.take(4)) queueItemForSong(row)], startIndex: 1);
    await player.seekTo(5000);
  });

  tearDown(() async {
    container.dispose();
    player.dispose();
    await db.close();
  });

  for (final isPlaying in [true, false]) {
    test('a ${isPlaying ? 'playing' : 'paused'} song shows its new title and goes on', () async {
      if (!isPlaying) await player.pause();
      library.songs = [
        library.songs[0],
        songRecord(2, title: 'Renamed 2', dateModifiedSec: 1700000009),
        library.songs[2],
        songRecord(4, title: 'Renamed 4', dateModifiedSec: 1700000009),
        library.songs[4],
      ];
      final commandsBefore = player.commandCount;
      await scan();

      expect(
        player.commandCount - commandsBefore,
        2,
        reason: 'one to read the queue, one to change it',
      );
      expect(
        [for (final item in player.queue) item.title],
        ['Made-up song 1', 'Renamed 2', 'Made-up song 3', 'Renamed 4'],
      );
      final state = player.state;
      expect(state.queueSongIds, ids.take(4));
      expect((state.currentIndex, state.isPlaying, state.positionMs), (1, isPlaying, 5000));
    });
  }

  test('a scan that finds the same tags sends the player nothing', () async {
    final commandsBefore = player.commandCount;
    await scan();
    library.songs = [songRecord(1, sizeBytes: 3000001), ...library.songs.skip(1)];
    await scan();
    expect(player.commandCount, commandsBefore);
  });

  test('a song that is not in the queue leaves it alone', () async {
    library.songs = [...library.songs.take(4), songRecord(5, title: 'Renamed 5')];
    final commandsBefore = player.commandCount;
    await scan();
    expect(player.commandCount - commandsBefore, 1, reason: 'only to read the queue');
  });
}
