import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/song_sort.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/playlists/playlist_editor.dart';
import 'package:music_player/features/playlists/playlist_names.dart';
import 'package:music_player/features/playlists/order/playlist_order.dart';
import 'package:music_player/features/playlists/playlist_view_model.dart';
import 'package:music_player/features/playlists/playlists_actions.dart';
import 'package:music_player/features/playlists/playlists_view_model.dart';

import 'playlist_test_kit.dart';

String _numbered(int number) => 'New playlist $number';

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 30));

void main() {
  group('playlist names', () {
    test('suggests the base name, then numbers it when taken', () {
      expect(suggestPlaylistName('New playlist', _numbered, ['Road trip']), 'New playlist');
      expect(
        suggestPlaylistName('New playlist', _numbered, [' new playlist ', 'New playlist 2']),
        'New playlist 3',
      );
    });

    test('a blank name is refused', () {
      expect(checkPlaylistName('  '), PlaylistNameProblem.empty);
      expect(checkPlaylistName('Road trip'), isNull);
    });

    test('a name another playlist has is refused, ignoring case and outer spaces', () {
      const taken = ['Road Trip', 'Gym'];
      expect(checkPlaylistName('  road trip ', takenNames: taken), PlaylistNameProblem.taken);
      expect(checkPlaylistName('GYM', takenNames: taken), PlaylistNameProblem.taken);
      expect(checkPlaylistName('Road trips', takenNames: taken), isNull);
      expect(checkPlaylistName('Road trip'), isNull, reason: 'no other playlists');
    });
  });

  late AppDatabase db;
  late List<int> songIds;
  late ProviderContainer container;
  final played = <(List<int>, int, bool)>[];
  final playedFrom = <String?>[];

  setUp(() async {
    (db, songIds) = await seededDatabase();
    played.clear();
    playedFrom.clear();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        playlistsActionsProvider.overrideWithValue(
          PlaylistsActions(
            onPlaySongs: (ids, {startIndex = 0, shuffle = false, listName, source, listId}) {
              played.add((ids, startIndex, shuffle));
              playedFrom.add(listName);
            },
          ),
        ),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('Playlists view model lists playlists and counts favourites', () async {
    final sub = container.listen(playlistsViewModelProvider, (_, _) {});
    final repo = container.read(playlistRepositoryProvider);
    final id = await repo.create('Road trip');
    await repo.addSongs(id, [songIds[0], songIds[1]]);
    await container.read(favouritesRepositoryProvider).addFavourite(songIds[2]);
    await _settle();
    final state = sub.read();
    expect(state.isLoading, isFalse);
    // The row keeps the length and the cover songs for "2 songs · 6 min" and its cover stack.
    expect(state.playlists, [
      PlaylistRowItem(
        id: id,
        name: 'Road trip',
        songCount: 2,
        totalDurationMs: 180000 + 181000,
        coverSongIds: [songIds[0], songIds[1]],
      ),
    ]);
    expect(state.favouriteCount, 1);
    expect(state.canExportAll, isTrue);
    expect(
      container.read(playlistsViewModelProvider.notifier).suggestName('New playlist', _numbered),
      'New playlist',
    );
  });

  test(
    'delete then Undo brings everything back: id, name, times, order, sort, missing songs',
    () async {
      final playlists = container.read(playlistRepositoryProvider);
      final id = await playlists.create('Road trip');
      await playlists.addSongs(id, [songIds[2], songIds[0], songIds[2]]);
      await (db.update(
        db.songs,
      )..where((s) => s.id.equals(songIds[0]))).write(const SongsCompanion(isMissing: Value(true)));
      const byYear = SongSortChoice(SongSortKey.year, SortDirection.descending);
      await playlists.saveSort(id, byYear);
      final before = (await playlists.playlistById(id), await playlists.entries(id));

      final deleted = await playlists.delete(id);
      expect(await playlists.playlistById(id), isNull);
      await playlists.restore(deleted!);

      expect(await playlists.playlistById(id), before.$1);
      expect((await playlists.playlistById(id))!.sort, byYear);
      expect(await playlists.entries(id), before.$2);
    },
  );

  test('Undo of a delete whose name is taken by now: it comes back with a number', () async {
    final playlists = container.read(playlistRepositoryProvider);
    final smart = container.read(smartPlaylistRepositoryProvider);
    final id = await playlists.create('Road trip');
    final smartId = await smart.create('Quiet focus', const []);
    final deleted = await playlists.delete(id);
    final deletedSmart = await smart.delete(smartId);
    await playlists.create('road trip');
    await playlists.create('Road trip 2');
    await playlists.create('Quiet focus');
    await playlists.restore(deleted!);
    await smart.restore(deletedSmart!);
    expect((await playlists.playlistById(id))!.name, 'Road trip 3');
    expect((await smart.byId(smartId))!.name, 'Quiet focus 2');
  });

  test('many songs leave a playlist, and come back, in one step each', () async {
    final playlists = container.read(playlistRepositoryProvider);
    final editor = container.read(playlistEditorProvider);
    final id = await playlists.create('Road trip');
    // A song twice, and places at both ends.
    final before = [songIds[0], songIds[1], songIds[2], songIds[0]];
    await playlists.addSongs(id, before);
    final seen = <List<int>>[];
    final sub = playlists
        .watchEntrySongs(id)
        .listen((e) => seen.add([for (final s in e) s.songId]));
    addTearDown(sub.cancel);
    await _settle();
    final removed = await editor.removeSongs(id, {songIds[0], songIds[2]});
    await _settle();
    // A song added meanwhile stays last.
    await playlists.addSongs(id, [songIds[1]]);
    await _settle();
    await editor.restore(removed);
    await _settle();
    expect(seen, [
      before,
      [songIds[1]],
      [songIds[1], songIds[1]],
      [...before, songIds[1]],
    ]);
    expect([for (final e in await playlists.entries(id)) e.position], [0, 1, 2, 3, 4]);
  });

  test(
    'Undo of a removal: a song that is gone stays out, and a deleted playlist stays deleted',
    () async {
      final playlists = container.read(playlistRepositoryProvider);
      final editor = container.read(playlistEditorProvider);
      final id = await playlists.create('Road trip');
      await playlists.addSongs(id, [songIds[0], songIds[1], songIds[2]]);
      final removed = await editor.removeSongs(id, {songIds[0], songIds[1]});
      await (db.delete(db.songs)..where((s) => s.id.equals(songIds[0]))).go();
      await editor.restore(removed);
      expect([for (final e in await playlists.entries(id)) e.songId], [songIds[1], songIds[2]]);
      final again = await editor.removeAt(id, 0);
      await playlists.delete(id);
      await editor.restore(again);
      expect(await playlists.entries(id), isEmpty);
    },
  );

  test('Undo of a delete leaves out a song that left the library since', () async {
    final playlists = container.read(playlistRepositoryProvider);
    final id = await playlists.create('Road trip');
    await playlists.addSongs(id, [songIds[2], songIds[0]]);
    final deleted = await playlists.delete(id);
    await (db.delete(db.songs)..where((s) => s.id.equals(songIds[2]))).go();
    await playlists.restore(deleted!);
    expect([for (final e in await playlists.entries(id)) e.songId], [songIds[0]]);
  });

  test('playlist page: move, remove and Undo to the same place', () async {
    final repo = container.read(playlistRepositoryProvider);
    final id = await repo.create('Road trip');
    await repo.addSongs(id, [songIds[0], songIds[1], songIds[2]]);
    final provider = playlistViewModelProvider(id);
    final sub = container.listen(provider, (_, _) {});
    await _settle();
    expect(sub.read().name, 'Road trip');
    expect(
      [for (final s in sub.read().songs) s.title],
      ['Paper Lanterns', 'Glass River', 'Éclair de lune'],
    );

    final viewModel = container.read(provider.notifier);
    container.listen(playlistOrderProvider(id), (_, _) {});
    final order = container.read(playlistOrderProvider(id).notifier)..start();
    order.move(sub.read().entryIds[0], 1);
    await order.finish();
    await _settle();
    expect([for (final s in sub.read().songs) s.id], [songIds[1], songIds[0], songIds[2]]);

    final removed = await viewModel.removeAt(1);
    await _settle();
    expect([for (final s in sub.read().songs) s.id], [songIds[1], songIds[2]]);
    await container.read(playlistEditorProvider).restore(removed);
    await _settle();
    expect([for (final s in sub.read().songs) s.id], [songIds[1], songIds[0], songIds[2]]);
  });

  test('playlist page notices when its playlist is deleted', () async {
    final id = await container.read(playlistRepositoryProvider).create('Gone soon');
    final sub = container.listen(playlistViewModelProvider(id), (_, _) {});
    await _settle();
    await container.read(playlistRepositoryProvider).delete(id);
    await _settle();
    expect(sub.read().isGone, isTrue);
  });
}
