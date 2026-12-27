import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/queries/lyric_shift_queries.dart';
import 'package:music_player/data/repositories/favourites_repository.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';

import 'test_kit.dart';

const String _oldFolder = 'Music/Old/';
const String _newFolder = 'Music/New/';
const int _sizeBytes = 5123456;
const int _lengthMs = 215000;

/// Another song of the library, which stays where it is.
final ScannedSong _other = scannedSong(1);

/// `a.mp3` in [folder]. The titles differ from file to file: only name, size and length count.
ScannedSong _song(
  int mediaStoreId,
  String folder, {
  String fileName = 'a.mp3',
  int sizeBytes = _sizeBytes,
  int durationMs = _lengthMs,
  int dateModifiedSec = 1700000000,
  bool hasNoLength = false,
}) => scannedSong(
  mediaStoreId,
  relativePath: folder,
  fileName: fileName,
  sizeBytes: sizeBytes,
  durationMs: durationMs,
  dateModifiedSec: dateModifiedSec,
  hasNoLength: hasNoLength,
);

void main() {
  late AppDatabase db;
  late LibraryRepository library;

  setUp(() {
    db = inMemoryDatabase();
    library = LibraryRepository(db, FixedClock(DateTime(2026, 12, 27)).asClock);
  });
  tearDown(() => db.close());

  Future<Song> songIn(String folder) async => (await db.songQueries.allSongs()).singleWhere(
    (song) => song.relativePath == folder && !song.isMissing,
  );

  /// Scans [before], and gives the row of the song in the old folder.
  Future<int> oldSongId(List<ScannedSong> before) async {
    await library.applyScan(before);
    return (await songIn(_oldFolder)).id;
  }

  group('a song copied to another folder and deleted in the old one', () {
    test('keeps the shift of its lyrics after a cut', () async {
      final id = await oldSongId([_other, _song(2, _oldFolder)]);
      await db.addLyricShift(id, {'times'}, 10000);
      await library.applyScan([_other, _song(9, _newFolder, dateModifiedSec: 1800000000)]);
      expect((await songIn(_newFolder)).id, id);
      expect(await db.lyricShiftOf(id, 'times'), 10000);
    });

    test('keeps its heart, stars, plays and place in playlists', () async {
      final clock = FixedClock(DateTime(2026, 12, 27)).asClock;
      final favourites = FavouritesRepository(db, clock);
      final playlists = PlaylistRepository(db, clock);
      final id = await oldSongId([_other, _song(2, _oldFolder)]);
      final otherId = (await songIn(_other.relativePath)).id;
      await favourites.addFavourite(id);
      await favourites.setRating(id, 4);
      await seedPlay(db, id, DateTime(2026, 12, 1));
      final playlistId = await playlists.createWithSongs('Evening', [id, otherId]);

      // The copy has a new change date, as after a copy on a computer.
      final report = await library.applyScan([
        _other,
        _song(9, _newFolder, dateModifiedSec: 1800000000),
      ]);

      expect(report.toString(), 'LibrarySyncReport(added 0, updated 1, unchanged 1, missing 0)');
      // The queue, covers and loudness follow the new MediaStore id.
      expect(report.haveMediaStoreIdsMoved, isTrue);
      final moved = await songIn(_newFolder);
      expect((moved.id, moved.mediaStoreId), (id, 9));
      expect(await favourites.isFavourite(moved.id), isTrue);
      expect(await favourites.ratingFor(moved.id), 4);
      expect((await db.select(db.playEvents).get()).single.songId, moved.id);
      expect(await playlists.presentSongIds(playlistId), [moved.id, otherId]);
    });

    test('is found when a scan ran before the copy was there', () async {
      final id = await oldSongId([_other, _song(2, _oldFolder)]);
      await library.applyScan([_other]);
      expect(await library.presentSongCount(), 1);

      await library.applyScan([_other, _song(9, _newFolder)]);

      expect((await songIn(_newFolder)).id, id);
    });

    test('is found again after each further move', () async {
      final id = await oldSongId([_song(2, _oldFolder)]);
      await library.applyScan([_song(9, _newFolder)]);
      await library.applyScan([_song(12, 'Music/Third/')]);
      expect((await songIn('Music/Third/')).id, id);
    });

    test('is found by Android’s guess of the length after a trim measured it', () async {
      final id = await oldSongId([_song(2, _oldFolder)]);
      await library.updateSongRows({
        id: const SongsCompanion(durationMs: Value(200000), guessedDurationMs: Value(_lengthMs)),
      });
      await library.applyScan([_song(9, _newFolder, dateModifiedSec: 1800000000)]);
      final moved = await songIn(_newFolder);
      expect((moved.id, moved.durationMs), (id, 200000));
    });

    test('gives its row to the copy, and an old file that comes back is a new song', () async {
      final id = await oldSongId([_song(2, _oldFolder)]);
      // The old folder was unticked, or its card taken out.
      await library.applyScan([_song(9, _newFolder)]);
      await library.applyScan([_song(2, _oldFolder), _song(9, _newFolder)]);
      expect((await songIn(_newFolder)).id, id);
      expect((await songIn(_oldFolder)).id, isNot(id));
      expect(await library.presentSongCount(), 2);
    });
  });

  group('in doubt it is a new song:', () {
    for (final (name, before, after) in [
      (
        'two new files fit',
        [_song(2, _oldFolder)],
        [_song(8, _newFolder), _song(9, 'Music/Third/')],
      ),
      (
        'two old songs fit',
        [_song(2, _oldFolder), _song(3, 'Music/Third/')],
        [_song(9, _newFolder)],
      ),
      ('another size', [_song(2, _oldFolder)], [_song(9, _newFolder, sizeBytes: _sizeBytes + 1)]),
      (
        'another length',
        [_song(2, _oldFolder)],
        [_song(9, _newFolder, durationMs: _lengthMs + 2001)],
      ),
      ('another file name', [_song(2, _oldFolder)], [_song(9, _newFolder, fileName: 'b.mp3')]),
      (
        'the size is not known',
        [_song(2, _oldFolder, sizeBytes: 0)],
        [_song(9, _newFolder, sizeBytes: 0)],
      ),
      (
        'the length is not known',
        [_song(2, _oldFolder, durationMs: 0, hasNoLength: true)],
        [_song(9, _newFolder, durationMs: 0, hasNoLength: true)],
      ),
      (
        'the old file is still there',
        [_song(2, _oldFolder)],
        [_song(2, _oldFolder), _song(9, _newFolder)],
      ),
    ]) {
      test(name, () async {
        final oldIds = {await oldSongId(before)};
        oldIds.addAll([for (final song in await db.songQueries.allSongs()) song.id]);

        await library.applyScan(after);

        expect(oldIds, isNot(contains((await songIn(_newFolder)).id)));
        final rowCount = (await db.songQueries.allSongs()).length;
        expect(
          rowCount,
          {
            for (final song in [...before, ...after]) song.path,
          }.length,
        );
      });
    }
  });

  test('a row that fits a file by its MediaStore id goes to that file', () async {
    final id = await oldSongId([_song(2, _oldFolder)]);
    // Renamed in its folder, while a copy with the old name was put elsewhere.
    await library.applyScan([_song(2, _oldFolder, fileName: 'renamed.mp3'), _song(9, _newFolder)]);
    expect((await songIn(_oldFolder)).id, id);
    expect((await songIn(_newFolder)).id, isNot(id));
  });

  test('a row that was at the path of a file goes to that file', () async {
    final id = await oldSongId([_song(2, _oldFolder)]);
    await library.applyScan([]);
    await library.applyScan([_song(8, _oldFolder), _song(9, _newFolder)]);
    expect((await songIn(_oldFolder)).id, id);
    expect((await songIn(_newFolder)).id, isNot(id));
  });

  test('a library of 20,000 songs moved to another folder keeps every song', () async {
    const songCount = 20000;
    List<ScannedSong> songsIn(String folder, int firstId) => [
      for (var i = 0; i < songCount; i++)
        _song(firstId + i, folder, fileName: 'song $i.mp3', sizeBytes: _sizeBytes + i),
    ];
    await library.applyScan(songsIn(_oldFolder, 1));
    final report = await library.applyScan(songsIn(_newFolder, 100000));
    expect((report.addedCount, report.updatedCount, report.missingCount), (0, songCount, 0));
  });
}
