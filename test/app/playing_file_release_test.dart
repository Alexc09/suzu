import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/playing_file_release.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/player_bar/song_queue_items.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../data/test_kit.dart';

void main() {
  test('the player moves past every song whose file changes', () async {
    final db = inMemoryDatabase();
    final player = FakePlayerService();
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        playerServiceProvider.overrideWithValue(player),
      ],
    );
    addTearDown(() async {
      container.dispose();
      player.dispose();
      await db.close();
    });
    final ids = await seedSongs(db, [for (var i = 1; i <= 4; i++) scannedSong(i)]);
    final songs = await container.read(libraryRepositoryProvider).songsByIds(ids);
    await player.setQueue([
      for (final song in songsInOrder(ids, songs)) queueItemForSong(song),
    ], startIndex: 1);
    final files = container.read(playingFileReleaseProvider);

    await files.release({ids[1], ids[2]});
    var state = await player.getState();
    expect((state.currentSongId, state.isPlaying), (ids[3], true));

    await files.release({ids[3]});
    state = await player.getState();
    expect((state.currentSongId, state.isPlaying), (ids[3], false));
  });
}
