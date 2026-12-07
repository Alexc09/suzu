import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/playlists/add_to_playlist_view_model.dart';
import 'package:music_player/features/playlists/playlist_editor.dart';
import 'package:music_player/features/playlists/playlist_names.dart';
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
            onPlaySongs: (ids, {startIndex = 0, shuffle = false, listName, source}) {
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

  test('delete then Undo brings everything back: id, name, times, order, missing songs', () async {
    final playlists = container.read(playlistRepositoryProvider);
    final id = await playlists.create('Road trip');
    await playlists.addSongs(id, [songIds[2], songIds[0], songIds[2]]);
    await (db.update(
      db.songs,
    )..where((s) => s.id.equals(songIds[0]))).write(const SongsCompanion(isMissing: Value(true)));
    final before = (await playlists.playlistById(id), await playlists.entries(id));

    final deleted = await playlists.delete(id);
    expect(await playlists.playlistById(id), isNull);
    await playlists.restore(deleted!);

    expect(await playlists.playlistById(id), before.$1);
    expect(await playlists.entries(id), before.$2);
  });

  test('Undo of a delete leaves out a song that left the library since', () async {
    final playlists = container.read(playlistRepositoryProvider);
    final id = await playlists.create('Road trip');
    await playlists.addSongs(id, [songIds[2], songIds[0]]);
    final deleted = await playlists.delete(id);
    await (db.delete(db.songs)..where((s) => s.id.equals(songIds[2]))).go();
    await playlists.restore(deleted!);
    expect([for (final e in await playlists.entries(id)) e.songId], [songIds[0]]);
  });

  test('playlist page: play, move, remove and Undo to the same place', () async {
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
    expect(sub.read().duration, const Duration(milliseconds: 180000 + 181000 + 182000));

    final viewModel = container.read(provider.notifier);
    viewModel.play(startIndex: 1);
    final (ids, startIndex, shuffle) = played.single;
    expect(ids, [songIds[0], songIds[1], songIds[2]]);
    expect((startIndex, shuffle), (1, false));
    expect(playedFrom.single, 'Road trip'); // "Playing from Road trip"

    await viewModel.moveDown(0);
    await _settle();
    expect([for (final s in sub.read().songs) s.songId], [songIds[1], songIds[0], songIds[2]]);

    final removed = await viewModel.removeAt(1);
    await _settle();
    expect([for (final s in sub.read().songs) s.songId], [songIds[1], songIds[2]]);
    await viewModel.undoRemove(removed);
    await _settle();
    expect([for (final s in sub.read().songs) s.songId], [songIds[1], songIds[0], songIds[2]]);
  });

  test('playlist page notices when its playlist is deleted', () async {
    final id = await container.read(playlistRepositoryProvider).create('Gone soon');
    final sub = container.listen(playlistViewModelProvider(id), (_, _) {});
    await _settle();
    await container.read(playlistRepositoryProvider).delete(id);
    await _settle();
    expect(sub.read().isGone, isTrue);
  });

  test('Add to playlist: shows Already in, toggles, and Undo reverses it', () async {
    final repo = container.read(playlistRepositoryProvider);
    final roadTrip = await repo.create('Road trip');
    final study = await repo.create('Study');
    await repo.addSongs(roadTrip, [songIds[0]]);
    final provider = addToPlaylistViewModelProvider(songIds[0]);
    final sub = container.listen(provider, (_, _) {});
    await _settle();
    expect(sub.read().isLoading, isFalse);
    expect(sub.read().holdingIds, {roadTrip});

    final viewModel = container.read(provider.notifier);
    final studyRow = sub.read().playlists.firstWhere((p) => p.id == study);
    final added = await viewModel.togglePlaylist(studyRow);
    await _settle();
    expect(added, isA<AddedToPlaylist>());
    expect(sub.read().holdingIds, {roadTrip, study});

    final roadRow = sub.read().playlists.firstWhere((p) => p.id == roadTrip);
    final removed = await viewModel.togglePlaylist(roadRow);
    await _settle();
    expect(removed, isA<RemovedFromPlaylist>());
    expect(sub.read().holdingIds, {study});

    final editor = container.read(playlistEditorProvider);
    final favourites = container.read(favouritesRepositoryProvider);
    Future<void> undo(PlaylistToggle t) => undoPlaylistToggle(
      t,
      songId: songIds[0],
      editor: editor,
      addFavourite: () => favourites.addFavourite(songIds[0]),
      removeFavourite: () => favourites.removeFavourite(songIds[0]),
    );
    await undo(removed);
    await undo(added);
    await _settle();
    expect(sub.read().holdingIds, {roadTrip});

    final hearted = await viewModel.toggleFavourite('Favourites');
    await _settle();
    expect(hearted, isA<AddedToFavourites>());
    expect(sub.read().isFavourite, isTrue);
    await undo(hearted);
    await _settle();
    expect(sub.read().isFavourite, isFalse);
  });
}
