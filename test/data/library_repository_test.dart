import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/library_repository.dart';

import 'test_kit.dart';

void main() {
  late AppDatabase db;
  late LibraryRepository repo;

  setUp(() {
    db = inMemoryDatabase();
    repo = LibraryRepository(db, FixedClock(DateTime(2026, 3, 1)).asClock);
  });
  tearDown(() => db.close());

  Future<Map<int, Song>> songsByMediaStoreId() async => {
        for (final s in await db.songQueries.allSongs()) s.mediaStoreId: s,
      };

  test('first scan adds every song', () async {
    final report =
        await repo.applyScan([scannedSong(1), scannedSong(2), scannedSong(3)]);
    expect(report.addedCount, 3);
    expect(await repo.presentSongCount(), 3);
  });

  test('rescan keeps ids, updates changed songs and marks missing ones',
      () async {
    await repo.applyScan([scannedSong(1), scannedSong(2), scannedSong(3)]);
    final before = await songsByMediaStoreId();

    final report = await repo.applyScan([
      scannedSong(1),
      scannedSong(2, title: 'Renamed'),
      scannedSong(4),
    ]);

    expect(report.toString(),
        'LibrarySyncReport(added 1, updated 1, unchanged 1, missing 1)');
    final after = await songsByMediaStoreId();
    expect(after[1]!.id, before[1]!.id);
    expect(after[2]!.id, before[2]!.id);
    expect(after[2]!.title, 'Renamed');
    expect(after[3]!.isMissing, isTrue);
    expect(after[4]!.isMissing, isFalse);
    expect(await repo.presentSongCount(), 3);
  });

  test('a length that Android does not know stays once the analysis has saved it', () async {
    final ids = await seedSongs(db, [scannedSong(1, durationMs: 0)]);
    Future<int> lengthMs() async => (await db.songQueries.songById(ids.single))!.durationMs;
    // The analysis saves the length while a scan that has read the rows is at work.
    final duringScan = LibraryRepository(
      db,
      FixedClock(DateTime(2026, 3, 1)).asClock,
      songFilesChanged: (_, {required isSoundSame}) =>
          db.songQueries.fillInLengths({ids.single: 78000}),
    );
    await duringScan.applyScan([scannedSong(1, durationMs: 0, title: 'New title', sizeBytes: 5)]);
    expect((await db.songQueries.songById(ids.single))!.title, 'New title');
    expect(await lengthMs(), 78000);
    await repo.applyScan([scannedSong(1, durationMs: 0, title: 'New title', sizeBytes: 5)]);
    expect(await lengthMs(), 78000);
  });

  test('a new MediaStore id with the same path keeps the song id', () async {
    await repo.applyScan([scannedSong(1, fileName: 'a.mp3')]);
    final oldId = (await db.songQueries.allSongs()).single.id;

    await repo.applyScan([scannedSong(99, fileName: 'a.mp3')]);

    final songs = await db.songQueries.allSongs();
    expect(songs, hasLength(1));
    expect(songs.single.id, oldId);
    expect(songs.single.mediaStoreId, 99);
  });

  test('a missing song that comes back is present again with its id',
      () async {
    await repo.applyScan([scannedSong(1), scannedSong(2)]);
    final id = (await songsByMediaStoreId())[2]!.id;
    await repo.applyScan([scannedSong(1)]);
    expect((await songsByMediaStoreId())[2]!.isMissing, isTrue);

    final report = await repo.applyScan([scannedSong(1), scannedSong(2)]);

    expect(report.updatedCount, 1);
    final back = (await songsByMediaStoreId())[2]!;
    expect(back.id, id);
    expect(back.isMissing, isFalse);
  });

  test('a song missing twice is not counted missing again', () async {
    await repo.applyScan([scannedSong(1), scannedSong(2)]);
    await repo.applyScan([scannedSong(1)]);
    final report = await repo.applyScan([scannedSong(1)]);
    expect(report.missingCount, 0);
  });

  test('picked folders are replaced as a whole', () async {
    await repo.setPickedFolders([
      const PickedFolder(path: '/a', relativePath: 'A/'),
      const PickedFolder(path: '/b', relativePath: 'B/'),
    ]);
    await repo
        .setPickedFolders([const PickedFolder(path: '/c', relativePath: 'C/')]);
    expect([for (final f in await repo.pickedFolders()) f.path], ['/c']);
  });
}
