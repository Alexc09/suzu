import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/delete/song_deleter.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/providers.dart';

import '../features/player_bar/player_test_kit.dart';

void main() {
  late PlayerHarness h;
  late FakeSongTrashService trash;

  setUp(() async {
    trash = FakeSongTrashService();
    h = await PlayerHarness.start(
      songCount: 6,
      overrides: [songTrashServiceProvider.overrideWithValue(trash)],
    );
  });
  tearDown(() => h.dispose());

  SongDeleter deleter() => h.container.read(songDeleterProvider);
  Future<List<int>> libraryIds() async => [
    for (final song in await h.container.read(libraryRepositoryProvider).watchPresentSongs().first)
      song.id,
  ];
  Future<int> mediaStoreIdOf(int songId) async =>
      (await h.container.read(libraryRepositoryProvider).songsByIds([songId])).single.mediaStoreId;

  test('deletes: files to the trash in one call, songs leave the lists, '
      'playlists and favourites are kept for Undo', () async {
    final [a, b, c, ...] = h.songIds;
    final playlists = h.container.read(playlistRepositoryProvider);
    final playlistId = await playlists.createWithSongs('Road trip', [a, b, c]);
    await h.container.read(favouritesRepositoryProvider).addFavourite(b);

    final outcome = await deleter().delete([b, c]);

    expect(outcome, isA<SongsDeleted>());
    expect('${trash.calls}', '${[([await mediaStoreIdOf(b), await mediaStoreIdOf(c)], true)]}');
    expect(await libraryIds(), isNot(contains(b)));
    expect(await libraryIds(), isNot(contains(c)));
    expect(
      [for (final e in await playlists.entries(playlistId)) e.songId],
      [a, b, c],
      reason: 'entries stay while the songs are hidden',
    );

    final back = await deleter().undo((outcome as SongsDeleted).deleted);

    expect(back, [b, c]);
    expect(trash.trashed, isEmpty);
    expect(await libraryIds(), containsAll([a, b, c]));
    final favourites = await h.container.read(favouritesRepositoryProvider).watchFavouriteSongIds().first;
    expect(favourites, [b]);
  });

  test('the playing song deleted: playback moves on; Undo puts it back before it', () async {
    final ids = h.songIds;
    await h.controller.playSongs(ids, listName: 'Library', startIndex: 2);

    final outcome = await deleter().delete([ids[2]]) as SongsDeleted;

    expect(h.queue, [ids[0], ids[1], ids[3], ids[4], ids[5]]);
    expect(h.player.state.currentSongId, ids[3]);
    expect(h.player.state.isPlaying, isTrue);

    await deleter().undo(outcome.deleted);

    expect(h.queue, ids);
    expect(h.player.state.currentSongId, ids[3], reason: 'playback stays on the song playing now');
  });

  test('songs before and after the current one: it keeps playing, one change per side', () async {
    final ids = h.songIds;
    await h.controller.playSongs(ids, listName: 'Library', startIndex: 3);
    final before = h.player.commandCount;

    final outcome = await deleter().delete([ids[0], ids[5]]) as SongsDeleted;

    expect(h.queue, [ids[1], ids[2], ids[3], ids[4]]);
    expect(h.player.state.currentSongId, ids[3]);
    expect(h.player.commandCount - before, 3, reason: 'one state read, then one change per side');

    await deleter().undo(outcome.deleted);
    expect(h.queue, ids);
    expect(h.player.state.currentSongId, ids[3]);
  });

  test('a refused Android prompt deletes nothing', () async {
    trash.allowPrompt = false;
    expect(await deleter().delete([h.songIds.first]), isA<NothingDeleted>());
    expect(await libraryIds(), unorderedEquals(h.songIds));
  });

  test('Android 10 has no trash: nothing is deleted', () async {
    trash.isSupported = false;
    expect(await deleter().delete([h.songIds.first]), isA<DeleteNotSupported>());
    expect(await libraryIds(), unorderedEquals(h.songIds));
  });

  test('a refused Undo prompt keeps the songs hidden', () async {
    final outcome = await deleter().delete([h.songIds.first]) as SongsDeleted;
    trash.allowPrompt = false;
    expect(await deleter().undo(outcome.deleted), isEmpty);
    expect(await libraryIds(), isNot(contains(h.songIds.first)));
  });
}
