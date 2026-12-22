import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/playing_file_release.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/features/player_bar/song_queue_items.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../data/test_kit.dart';
import '../features/player_bar/player_test_kit.dart';
import '../features/queue/queue_test_kit.dart';

void main() {
  late AppDatabase db;
  late FakePlayerService player;
  late ProviderContainer container;
  late List<int> ids;
  late PlayingFileRelease files;

  setUp(() async {
    db = inMemoryDatabase();
    player = FakePlayerService();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        playerServiceProvider.overrideWithValue(player),
      ],
    );
    ids = await seedSongs(db, [for (var i = 1; i <= 4; i++) scannedSong(i)]);
    final songs = await container.read(libraryRepositoryProvider).songsByIds(ids);
    await player.setQueue([
      for (final song in songsInOrder(ids, songs)) queueItemForSong(song),
    ], startIndex: 1);
    files = container.read(playingFileReleaseProvider);
  });

  tearDown(() async {
    container.dispose();
    player.dispose();
    await db.close();
  });

  test('the player moves past every song whose file changes', () async {
    await files.release({ids[1], ids[2]});
    var state = await player.getState();
    expect((state.currentSongId, state.isPlaying), (ids[3], true));

    await files.release({ids[3]});
    state = await player.getState();
    expect((state.currentSongId, state.isPlaying), (ids[3], false));
  });

  test('new tags go to the queue in one change, and the song plays on', () async {
    await player.seekTo(5000);
    await container.read(libraryRepositoryProvider).updateSongRows({
      for (final id in [ids[1], ids[3]]) id: SongsCompanion(title: Value('New $id')),
    });
    final commandsBefore = player.commandCount;

    await files.showNewTags({ids[1], ids[3], 999});

    // One to read the queue, one to change it.
    expect(player.commandCount - commandsBefore, 2);
    expect(player.queue[1].title, 'New ${ids[1]}');
    expect(player.queue[3].title, 'New ${ids[3]}');
    final state = player.state;
    expect(state.queueSongIds, ids);
    expect((state.currentIndex, state.isPlaying, state.positionMs), (1, true, 5000));
  });

  for (final isPlayNext in [true, false]) {
    test('back at the song after a failed write, the next one is still added by you '
        '(${isPlayNext ? 'Play next' : 'Add to end'})', () async {
      final h = await PlayerHarness.start(songCount: 8, overrides: queueOverrides());
      final [first, second, third, added, ...] = h.songIds;
      await h.controller.playSongs([first, if (isPlayNext) second], listName: 'Rainy Day Mix');
      isPlayNext ? await h.controller.playNext(added) : await h.controller.addToEnd(added);
      await h.controller.addToEnd(third);
      await pumpEventQueue();
      final session = h.container.read(playerControllerProvider);
      final queue = h.queue;

      final goBack = await h.container.read(playingFileReleaseProvider).leave({first});
      await pumpEventQueue();
      expect(h.player.state.currentSongId, added);
      expect(h.container.read(playerControllerProvider), isNot(session));
      await goBack();
      await pumpEventQueue();

      expect(h.player.state.currentSongId, first);
      expect(h.queue, queue);
      expect(h.container.read(playerControllerProvider), session);
    });
  }

  test('a song that the user went on to meanwhile gets no mark back', () async {
    final h = await PlayerHarness.start(songCount: 8, overrides: queueOverrides());
    final [first, second, added, ...] = h.songIds;
    await h.controller.playSongs([first, second], listName: 'Rainy Day Mix');
    await h.controller.playNext(added);
    await pumpEventQueue();

    final goBack = await h.container.read(playingFileReleaseProvider).leave({first});
    await h.player.skipToIndex(2);
    await pumpEventQueue();
    await goBack();
    await pumpEventQueue();

    expect(h.player.state.currentSongId, second);
    expect(h.container.read(playerControllerProvider).addedByYouSongIds, isEmpty);
  });
}
