import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/data/queries/playlist_queries.dart';

import 'test_kit.dart';

/// The lists that read their rows by column name give what drift's own row classes hold, also for
/// empty columns, and their streams follow every table they read.
void main() {
  late AppDatabase db;
  late List<int> ids;

  setUp(() async {
    db = inMemoryDatabase();
    ids = await seedSongs(db, [for (var i = 1; i <= 6; i++) scannedSong(i, durationMs: i * 1000)]);
    await db.songQueries.updateSongRows({
      ids[0]: const SongsCompanion(year: Value(1999), trackNumber: Value(2003)),
      ids[1]: const SongsCompanion(year: Value(null), trackNumber: Value(null), artist: Value('')),
      ids[2]: const SongsCompanion(title: Value("it's ほたる 100%"), durationMs: Value(0)),
      ids[5]: const SongsCompanion(isMissing: Value(true)),
    });
  });
  tearDown(() => db.close());

  LibrarySong slim(Song s) => LibrarySong(
    id: s.id,
    mediaStoreId: s.mediaStoreId,
    title: s.title,
    artist: s.artist,
    album: s.album,
    relativePath: s.relativePath,
    durationMs: s.durationMs,
    dateAddedSec: s.dateAddedSec,
    year: s.year,
    trackNumber: s.trackNumber,
  );

  Future<List<Song>> present() async => [
    for (final s in await db.songQueries.allSongs())
      if (!s.isMissing) s,
  ];

  /// Saves an analysis with this tempo and loudness (null: not known).
  Future<void> analyse(int songId, {double? bpm, double? loudness}) async {
    await seedAnalysis(db, songId, embedding: Float32List(8));
    await (db.update(db.songAnalysis)..where((a) => a.songId.equals(songId))).write(
      SongAnalysisCompanion(bpm: Value(bpm), loudnessLufs: Value(loudness)),
    );
  }

  test('songs and their files', () async {
    final songs = await present();
    expect(songs, hasLength(5));
    final slimSongs = songs.map(slim).toList();
    expect(await db.songQueries.watchLibrarySongs().first, slimSongs);
    expect(await db.songQueries.librarySongsByIds(ids), slimSongs);
    expect(await db.songQueries.presentSongFiles(), {
      for (final s in songs)
        s.id: (path: '${s.relativePath}${s.fileName}', modifiedSec: s.dateModifiedSec),
    });
  });

  test(
    'tempos and loudness: whole numbers come back as doubles, songs without one are left out',
    () async {
      await analyse(ids[0], bpm: 120, loudness: -9);
      await analyse(ids[1], bpm: 98.5);
      await analyse(ids[2], loudness: -14.25);
      await analyse(ids[5], bpm: 100, loudness: -8);
      expect(await db.analysisQueries.presentBpmByMediaStoreId(const Tuning().longMixes), {
        1: 120.0,
        2: 98.5,
      });
      expect(await db.analysisQueries.presentLoudnessByMediaStoreId(), {1: -9.0, 3: -14.25});
    },
  );

  group('playlist entries', () {
    late int first;
    late int second;

    setUp(() async {
      final now = DateTime(2026);
      first = await db.playlistQueries.insertPlaylist('b', now);
      second = await db.playlistQueries.insertPlaylist('A', now);
      await db.playlistQueries.insertPlaylist('empty', now);
      await db.playlistQueries.insertEntries([
        PlaylistSongsCompanion.insert(playlistId: first, songId: ids[5], position: 1),
        PlaylistSongsCompanion.insert(playlistId: first, songId: ids[1], position: 0),
        PlaylistSongsCompanion.insert(playlistId: first, songId: ids[1], position: 2),
        PlaylistSongsCompanion.insert(playlistId: second, songId: ids[0], position: 0),
      ]);
    });

    List<(int, int, LibrarySong?)> shape(List<PlaylistEntrySong> entries) => [
      for (final e in entries) (e.entryId, e.songId, e.song),
    ];

    test('of one playlist, a missing song without its columns', () async {
      final songs = {for (final s in await present()) s.id: slim(s)};
      expect(shape(await db.playlistQueries.watchEntrySongs(first).first), [
        for (final e in await db.playlistQueries.entries(first)) (e.id, e.songId, songs[e.songId]),
      ]);
      expect(await db.playlistQueries.presentSongIds(first), [ids[1], ids[1]]);
    });

    test('of all playlists, by name and place', () async {
      final all = await db.playlistQueries.allEntriesWithPlaylistNames();
      expect(
        [for (final e in all) (e.playlistId, e.playlistName, e.songId, e.position)],
        [
          (second, 'A', ids[0], 0),
          (first, 'b', ids[1], 0),
          (first, 'b', ids[5], 1),
          (first, 'b', ids[1], 2),
        ],
      );
    });

    test('the stream follows the entries and the songs', () async {
      final stream = StreamIterator(db.playlistQueries.watchEntrySongs(first).map(shape));
      addTearDown(stream.cancel);
      expect(await stream.moveNext(), isTrue);
      expect(stream.current, hasLength(3));
      final entry = (await db.playlistQueries.entries(
        first,
      )).last; // the second time of the same song
      await db.playlistQueries.deleteEntry(entry.id);
      expect(await stream.moveNext(), isTrue);
      expect(stream.current, hasLength(2));
      await db.songQueries.setSongsMissing([ids[5]], isMissing: false);
      expect(await stream.moveNext(), isTrue);
      expect(stream.current.last.$3?.id, ids[5]);
    });
  });
}
