import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/library_repository.dart';

import 'test_kit.dart';

/// Android finds no length in some files, however often it reads them. Song 1 is one; its row has the
/// length that the song analysis measured.
void main() {
  late AppDatabase db;
  late LibraryRepository library;
  late int id;
  late List<(List<int>, bool)> toldAnalysis;

  const measuredMs = 78000;

  ScannedSong file({
    String? title,
    String artist = 'Artist A',
    int sizeBytes = 4000000,
    int dateModifiedSec = 1700000000,
    String fileName = 'song 1.m4a',
    int mediaStoreId = 1,
    bool isRead = true,
  }) => scannedSong(
    mediaStoreId,
    fileName: fileName,
    title: title,
    artist: artist,
    durationMs: 0,
    sizeBytes: sizeBytes,
    dateModifiedSec: dateModifiedSec,
    hasNoLength: isRead,
  );

  setUp(() async {
    db = inMemoryDatabase();
    addTearDown(db.close);
    toldAnalysis = [];
    library = LibraryRepository(
      db,
      FixedClock(DateTime(2026, 12, 22)).asClock,
      songFilesChanged: (ids, {required isSoundSame}) async => toldAnalysis.add((ids, isSoundSame)),
    );
    id = (await seedSongs(db, [file()])).single;
    await db.songQueries.fillInLengths({id: measuredMs});
  });

  Future<Song> row() async => (await library.songsByIds([id])).single;

  /// A scan that finds what the last one found changes nothing and loads no cover again.
  Future<void> expectSettled(ScannedSong found) async {
    toldAnalysis.clear();
    final report = await library.applyScan([found]);
    expect(report.unchangedCount, 1);
    expect(report.changedCoverMediaStoreIds, isEmpty);
    expect(toldAnalysis, isEmpty);
  }

  test('tags changed in another app show, and the length stays', () async {
    final changed = file(artist: 'New artist', sizeBytes: 4000100, dateModifiedSec: 1700000100);
    await library.applyScan([changed]);
    final song = await row();
    expect((song.artist, song.sizeBytes, song.durationMs), ('New artist', 4000100, measuredMs));
    expect(toldAnalysis.single.$2, isTrue, reason: 'the sound is the same');
    await expectSettled(changed);
  });

  test('a file without a title tag, too: Android gives its name as title', () async {
    await library.updateSongRows({id: const SongsCompanion(title: Value('song 1'))});
    final changed = file(title: 'song 1', artist: 'New artist', sizeBytes: 4000100);
    await library.applyScan([changed]);
    expect(((await row()).artist, (await row()).durationMs), ('New artist', measuredMs));
    await expectSettled(changed);
  });

  test('with another title it may be another song: its length is measured again', () async {
    final changed = file(title: 'Other', sizeBytes: 9000000);
    await library.applyScan([changed]);
    final song = await row();
    expect((song.title, song.sizeBytes, song.durationMs), ('Other', 9000000, 0));
    final (ids, isSoundSame) = toldAnalysis.single;
    expect((ids.single, isSoundSame), (1, false));
    await expectSettled(changed);
  });

  test('after Edit tags the row gets the new size, so the song is found when it moves', () async {
    await library.updateSongRows({id: const SongsCompanion(title: Value('New title'))});
    final edited = file(title: 'New title', sizeBytes: 4000100, dateModifiedSec: 1700000100);
    await library.applyScan([edited]);
    expect(((await row()).sizeBytes, (await row()).durationMs), (4000100, measuredMs));
    await expectSettled(edited);

    final report = await library.applyScan([
      file(title: 'New title', sizeBytes: 4000100, fileName: 'renamed.m4a'),
    ]);
    expect(report.addedCount, 0);
    expect((await row()).fileName, 'renamed.m4a');
  });

  test(
    'a file that Android has not read yet changes nothing in the tags, size and length',
    () async {
      final before = await row();
      for (final title in ['song 1', 'a title given by the app that saved the file']) {
        await library.applyScan([
          file(title: title, artist: '', sizeBytes: 9000000, isRead: false),
        ]);
        expect(await row(), before);
      }
    },
  );

  for (final (name, paths) in [
    ('cut off', {file().path}),
    ('maybe cut off (Kotlin can’t say)', null),
  ]) {
    test('a file that is $name changes nothing in the tags, size and length', () async {
      final before = await row();
      await library.applyScan([file(title: 'song 1', sizeBytes: 9)], cutOffPaths: paths);
      expect(await row(), before);
    });
  }
}
