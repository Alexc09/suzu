import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/playlists/playlist_editor.dart';
import 'package:music_player/features/playlists/favourites_view_model.dart';
import 'package:music_player/features/playlists/order/playlist_order.dart';
import 'package:music_player/features/playlists/playlist_view_model.dart';
import 'package:music_player/features/playlists/playlists_view_model.dart';

import 'playlist_test_kit.dart';

/// Songs deleted from the phone are only marked missing (`setSongsMissing`), and Undo marks them
/// present again: every playlist screen must hide them at once and show them again at once.
void main() {
  late AppDatabase db;
  late List<int> songIds;
  late ProviderContainer container;

  setUp(() async {
    (db, songIds) = await seededDatabase();
    container = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));

  Future<void> setMissing(List<int> ids, bool isMissing) async {
    await container.read(libraryRepositoryProvider).setSongsMissing(ids, isMissing: isMissing);
    await settle();
  }

  Future<List<int>> entrySongIds(int playlistId) async => [
    for (final e in await container.read(playlistRepositoryProvider).entries(playlistId)) e.songId,
  ];

  test('a deleted song leaves a playlist page and comes back after Undo', () async {
    final [a, b, c, ...] = songIds;
    final id = await container.read(playlistRepositoryProvider).createWithSongs('Road trip', [
      a,
      b,
      c,
    ]);
    final sub = container.listen(playlistViewModelProvider(id), (_, _) {});
    await settle();

    await setMissing([b], true);
    expect([for (final s in sub.read().songs) s.id], [a, c]);
    expect(sub.read().entryPositions, [0, 2]);
    expect(await entrySongIds(id), [a, b, c], reason: 'the entry stays while the song is hidden');

    await setMissing([b], false);
    expect([for (final s in sub.read().songs) s.id], [a, b, c]);
  });

  test('a deleted song leaves Favourites and comes back after Undo', () async {
    final [a, b, ...] = songIds;
    final favourites = container.read(favouritesRepositoryProvider);
    await favourites.addFavourite(a);
    await favourites.addFavourite(b);
    final sub = container.listen(favouritesViewModelProvider, (_, _) {});
    await settle();
    expect(sub.read().songs, hasLength(2));

    await setMissing([a], true);
    expect([for (final s in sub.read().songs) s.id], [b]);

    await setMissing([a], false);
    expect({for (final s in sub.read().songs) s.id}, {a, b});
  });

  test('playlist summaries and the Favourites count leave out deleted songs, live', () async {
    final [a, b, c, ...] = songIds;
    final repo = container.read(playlistRepositoryProvider);
    await repo.createWithSongs('Road trip', [a, b, c]);
    await container.read(favouritesRepositoryProvider).addFavourite(a);
    final summaries = <PlaylistSummary>[];
    final subscription = repo.watchPlaylists().listen(
      (s) => summaries
        ..clear()
        ..addAll(s),
    );
    addTearDown(subscription.cancel);
    final page = container.listen(playlistsViewModelProvider, (_, _) {});
    await settle();
    expect(summaries.single.songCount, 3);
    expect(summaries.single.coverSongIds, [a, b]);

    await setMissing([a], true);
    final hidden = summaries.single;
    expect(hidden.songCount, 2);
    // seededDatabase: song i lasts 180000 + i * 1000 ms.
    expect(hidden.totalDurationMs, 181000 + 182000);
    expect(hidden.coverSongIds, [b, c]);
    expect(page.read().playlists.single.songCount, 2);
    expect(page.read().favouriteCount, 0);

    await setMissing([a], false);
    expect(summaries.single.songCount, 3);
    expect(summaries.single.totalDurationMs, 180000 + 181000 + 182000);
    expect(summaries.single.coverSongIds, [a, b]);
    expect(page.read().favouriteCount, 1);
  });

  group('editing with a hidden song in the middle', () {
    // Entries: a, b (hidden), c, d. Rows shown: a, c, d.
    late int playlistId;
    late List<int> ids;
    late PlaylistViewModel viewModel;
    late ProviderSubscription<PlaylistState> sub;

    setUp(() async {
      ids = songIds.sublist(0, 4);
      playlistId = await container
          .read(playlistRepositoryProvider)
          .createWithSongs('Road trip', ids);
      await container.read(libraryRepositoryProvider).setSongsMissing([ids[1]], isMissing: true);
      sub = container.listen(playlistViewModelProvider(playlistId), (_, _) {});
      viewModel = container.read(playlistViewModelProvider(playlistId).notifier);
      await settle();
      expect([for (final s in sub.read().songs) s.id], [ids[0], ids[2], ids[3]]);
    });

    test('songs that show share out their places; the hidden song keeps its own', () async {
      final provider = playlistOrderProvider(playlistId);
      container.listen(provider, (_, _) {});
      final order = container.read(provider.notifier)..start();
      order.move(sub.read().entryIds[0], 2); // a below d
      final undo = await order.finish();
      await settle();
      expect(await entrySongIds(playlistId), [ids[2], ids[1], ids[3], ids[0]]);
      expect([for (final s in sub.read().songs) s.id], [ids[2], ids[3], ids[0]]);

      // The hidden song came back since.
      await container.read(libraryRepositoryProvider).setSongsMissing([ids[1]], isMissing: false);
      undo!();
      await settle();
      expect(await entrySongIds(playlistId), ids);
    });

    test('remove takes out the row\'s own entry, and Undo puts it back there', () async {
      final removed = await viewModel.removeAt(1); // c
      await settle();
      expect(await entrySongIds(playlistId), [ids[0], ids[1], ids[3]]);
      expect([for (final s in sub.read().songs) s.id], [ids[0], ids[3]]);

      await container.read(playlistEditorProvider).restoreEntry(removed);
      await settle();
      expect(await entrySongIds(playlistId), ids);
    });
  });
}
