import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/song_sort.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/playlists/playlist_view_model.dart';
import 'package:music_player/features/playlists/shown_songs.dart';

import 'playlist_test_kit.dart';

/// Reports the playlist and its songs only when the test says so, in any order.
class _SteeredRepository extends PlaylistRepository {
  _SteeredRepository(AppDatabase db) : super(db, systemClock);

  final reportedRows = StreamController<List<PlaylistSummary>>();
  final reportedEntries = StreamController<List<PlaylistEntrySong>>();

  @override
  Stream<List<PlaylistSummary>> watchPlaylists() => reportedRows.stream;

  @override
  Stream<List<PlaylistEntrySong>> watchEntrySongs(int playlistId) => reportedEntries.stream;
}

/// The saved sort of a playlist's page against what the database reports, and when.
void main() {
  const byTitle = SongSortChoice.initial();
  const byLength = SongSortChoice(SongSortKey.length, SortDirection.ascending);

  late AppDatabase db;
  late _SteeredRepository repository;
  late ProviderContainer container;
  late PlaylistKey playlist;
  late List<PlaylistEntrySong> entries;

  setUp(() async {
    final List<int> ids;
    (db, ids) = await seededDatabase();
    repository = _SteeredRepository(db);
    final id = await repository.create('Road trip');
    // Paper Lanterns, Glass River.
    await repository.addSongs(id, [ids[0], ids[1]]);
    await repository.saveSort(id, byTitle);
    entries = await db.playlistQueries.watchEntrySongs(id).first;
    playlist = (isSmart: false, id: id);
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        playlistRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
  });

  Future<void> reportRow() async {
    repository.reportedRows.add([
      PlaylistSummary((await repository.playlistById(playlist.id))!, 2),
    ]);
    await pumpEventQueue();
  }

  test('songs read before the playlist\'s row wait for its saved sort', () async {
    final page = container.listen(playlistViewModelProvider(playlist.id), (_, _) {});
    final shown = container.listen(shownSongsProvider(playlist), (_, _) {});
    repository.reportedEntries.add(entries);
    await pumpEventQueue();
    expect(page.read().isLoading, isTrue);
    expect(shown.read().value, isNull);

    await reportRow();
    expect(page.read().isLoading, isFalse);
    final titles = [
      for (final entry in shown.read().value!.entries) (entry as SongEntry).song.title,
    ];
    expect(titles, ['Glass River', 'Paper Lanterns']);
  });

  test('after a pick, an older saved sort that is reported late changes nothing', () async {
    final sort = container.listen(playlistSortProvider(playlist), (_, _) {});
    expect(sort.read(), const SongSortChoice.myOrder());
    await reportRow();
    expect(sort.read(), byTitle);

    final older = (await repository.playlistById(playlist.id))!;
    await container.read(playlistSortProvider(playlist).notifier).pick(byLength);
    await reportRow();
    repository.reportedRows.add([PlaylistSummary(older, 2)]);
    await pumpEventQueue();
    expect(sort.read(), byLength);
    expect((await repository.playlistById(playlist.id))!.sort, byLength);
  });
}
