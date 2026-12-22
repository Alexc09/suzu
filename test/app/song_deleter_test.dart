import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/delete/song_deleter.dart';
import 'package:music_player/app/wiring/opened_files.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';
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
    expect(
      '${trash.calls}',
      '${[
        ([await mediaStoreIdOf(b), await mediaStoreIdOf(c)], true),
      ]}',
    );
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
    final favourites = await h.container
        .read(favouritesRepositoryProvider)
        .watchFavouriteSongIds()
        .first;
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

  test('the last queued song deleted while playing: the queue goes back to its first song, '
      'paused; Undo puts it back last', () async {
    final ids = h.songIds;
    await h.controller.playSongs(ids, listName: 'Library', startIndex: 5);

    final outcome = await deleter().delete([ids[5]]) as SongsDeleted;

    expect(h.queue, ids.sublist(0, 5));
    expect(h.player.state.currentSongId, ids[0]);
    expect(h.player.state.isPlaying, isFalse, reason: 'as when a queue runs out');

    await deleter().undo(outcome.deleted);
    expect(h.queue, ids);
    expect(h.player.state.currentSongId, ids[0]);
  });

  test('the last queued song deleted with Repeat all: the first song plays on', () async {
    final ids = h.songIds;
    await h.controller.playSongs(ids, listName: 'Library', startIndex: 5);
    await h.player.setRepeatMode(RepeatMode.all);

    await deleter().delete([ids[5]]);

    expect(h.player.state.currentSongId, ids[0]);
    expect(h.player.state.isPlaying, isTrue);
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

  group('an error after the files went to the trash still gives Undo', () {
    /// The deleter with [overrides] on top of the harness.
    SongDeleter deleterWith(List<Override> overrides) {
      final container = ProviderContainer(
        parent: h.container,
        overrides: [songDeleterProvider.overrideWith(SongDeleter.new), ...overrides],
      );
      addTearDown(container.dispose);
      return container.read(songDeleterProvider);
    }

    test('the queue step fails: the songs are deleted and hidden', () async {
      final a = h.songIds.first;
      final failing = deleterWith([
        playerServiceProvider.overrideWithValue(_PlayerThatCannotReadState()),
      ]);

      final outcome = await failing.delete([a]);

      expect(outcome, isA<SongsDeleted>());
      expect(await libraryIds(), isNot(contains(a)));
      await failing.undo((outcome as SongsDeleted).deleted);
      expect(trash.trashed, isEmpty);
      expect(await libraryIds(), contains(a));
    });

    test('hiding the songs fails: Undo still takes the files out of the trash', () async {
      final a = h.songIds.first;
      final failing = deleterWith([
        libraryRepositoryProvider.overrideWithValue(_LibraryThatCannotHide(h.db, systemClock)),
      ]);

      final outcome = await failing.delete([a]);

      expect(outcome, isA<SongsDeleted>());
      expect(trash.trashed, isNotEmpty);
      await failing.undo((outcome as SongsDeleted).deleted);
      expect(trash.trashed, isEmpty);
    });
  });

  test('with a file opened from another app in the queue: it stays, playing or not', () async {
    final file = songOfOpenedFile(const OpenedFile(songId: -1, title: 'Voice note'));
    await h.dispose();
    h = await PlayerHarness.start(
      songCount: 6,
      overrides: [
        songTrashServiceProvider.overrideWithValue(trash),
        openedFileSongProvider.overrideWithValue((id) async => id == -1 ? file : null),
      ],
    );
    final [a, b, c, ...] = h.songIds;
    await h.controller.playSongs([a, -1, b, c], listName: 'Voice note', openedFileId: -1);

    // The song before it plays and is deleted: the file is next.
    final first = await deleter().delete([a]) as SongsDeleted;
    expect(h.queue, [-1, b, c]);
    expect(h.player.state.currentSongId, -1);

    // The file plays on when a song after it is deleted.
    final second = await deleter().delete([c]) as SongsDeleted;
    expect(h.queue, [-1, b]);
    expect(h.player.state.currentSongId, -1);

    await deleter().undo(second.deleted);
    expect(h.queue, [-1, b, c]);
    await deleter().undo(first.deleted);
    expect(h.queue, [a, -1, b, c]);
    expect(h.player.state.currentSongId, -1);
  });
}

class _PlayerThatCannotReadState extends FakePlayerService {
  @override
  Future<PlayerState> getState() async => throw StateError('The player is gone.');
}

class _LibraryThatCannotHide extends LibraryRepository {
  _LibraryThatCannotHide(super.db, super.clock);

  @override
  Future<void> setSongsMissing(Iterable<int> songIds, {required bool isMissing}) async {
    if (isMissing) throw StateError('The database is locked.');
    return super.setSongsMissing(songIds, isMissing: isMissing);
  }
}
