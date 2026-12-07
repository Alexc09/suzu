import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/entry_order.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';

import 'test_kit.dart';

void main() {
  test('withOrder: known ids share out their places, the others stay', () {
    expect(withOrder([1, 2, 3], [3, 1, 2]), [3, 1, 2]);
    expect(withOrder([1, 9, 2, 3], [3, 2, 1]), [3, 9, 2, 1], reason: '9 came since');
    expect(withOrder([1, 3], [3, 2, 1]), [3, 1], reason: '2 left since');
    expect(withOrder([1, 2], [2, 2, 1]), [2, 1]);
    expect(withOrder([1, 2], []), [1, 2]);
    expect(withOrder([], [2, 1]), isEmpty);
  });

  group('PlaylistRepository.reorder', () {
    late AppDatabase db;
    late PlaylistRepository playlists;
    late int playlist;
    late List<int> songs;

    setUp(() async {
      db = inMemoryDatabase();
      playlists = PlaylistRepository(db, systemClock);
      songs = await seedSongs(db, [for (var i = 1; i <= 5; i++) scannedSong(i)]);
      playlist = await playlists.create('Made up');
      // The first song is in twice.
      await playlists.addSongs(playlist, [songs[0], songs[1], songs[2], songs[0]]);
    });
    tearDown(() => db.close());

    Future<List<int>> entryIds() async => [for (final e in await playlists.entries(playlist)) e.id];
    Future<void> expectPlaces(int count) async => expect([
      for (final e in await playlists.entries(playlist)) e.position,
    ], List.generate(count, (i) => i));

    test('tells two entries of one song apart, and returns the order from before', () async {
      final [a, b, c, a2] = await entryIds();
      expect(await playlists.reorder(playlist, [a2, c, a, b]), [a, b, c, a2]);
      expect(await entryIds(), [a2, c, a, b]);
      await expectPlaces(4);
      expect(await playlists.reorder(playlist, [a2, c, a, b]), isNull);
    });

    test('keeps a song added meanwhile and does not bring back a removed one', () async {
      final [a, b, c, a2] = await entryIds();
      final [d] = await playlists.addSongsReturningEntryIds(playlist, [songs[3]]);
      await playlists.removeEntries(playlist, [b]);
      final before = await playlists.reorder(playlist, [c, b, a2, a]);
      expect(await entryIds(), [c, a2, a, d]);
      await expectPlaces(4);

      final [e] = await playlists.addSongsReturningEntryIds(playlist, [songs[4]]);
      await playlists.reorder(playlist, before!);
      expect(await entryIds(), [a, c, a2, d, e], reason: 'Undo');
      await expectPlaces(5);
    });

    test('a playlist that is gone stays gone', () async {
      final order = (await entryIds()).reversed.toList();
      await playlists.delete(playlist);
      expect(await playlists.reorder(playlist, order), isNull);
      expect(await entryIds(), isEmpty);
    });
  });
}
