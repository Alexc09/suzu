import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/platform/models.dart' show ChordModel;

import 'test_kit.dart';

/// One made-up audio file: its size and length come from [sound], so two sounds never agree.
ScannedSong _file(
  int mediaStoreId,
  String fileName,
  int sound, {
  String? title,
  String folder = 'Music/Test/',
  String storage = '/storage/emulated/0/',
  int? sizeBytes,
  int? durationMs,
}) => scannedSong(
  mediaStoreId,
  relativePath: folder,
  storage: storage,
  fileName: fileName,
  title: title ?? 'Sound $sound',
  sizeBytes: sizeBytes ?? 1000000 + sound * 100000,
  durationMs: durationMs ?? 100000 + sound * 20000,
);

const String _card = '/storage/AAAA-1111/';
const String _otherCard = '/storage/BBBB-2222/';

typedef _Case = ({
  String name,

  /// The scans before the last one; the user marks a song's row after the first scan.
  List<List<ScannedSong>> before,
  List<ScannedSong> after,

  /// Path in the last scan → the title its row had in the first one; null for a new row.
  Map<String, String?> rows,
});

final List<_Case> _cases = [
  (
    name: 'all ids shifted',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'b.mp3', 2), _file(3, 'c.mp3', 3)],
    ],
    after: [_file(3, 'a.mp3', 1), _file(1, 'b.mp3', 2), _file(2, 'c.mp3', 3)],
    rows: {'a.mp3': 'Sound 1', 'b.mp3': 'Sound 2', 'c.mp3': 'Sound 3'},
  ),
  (
    name: 'ids partly overlapping, with a new file',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'b.mp3', 2)],
    ],
    after: [_file(2, 'a.mp3', 1), _file(9, 'b.mp3', 2), _file(1, 'new.mp3', 4)],
    rows: {'a.mp3': 'Sound 1', 'b.mp3': 'Sound 2', 'new.mp3': null},
  ),
  (
    name: 'ids shifted, and an id lands on a file of the same size only',
    before: [
      [_file(1, 'a.mp3', 1, sizeBytes: 5000), _file(2, 'b.mp3', 2)],
    ],
    // b.mp3 was replaced by another song that has the size of a.mp3 and its old id.
    after: [_file(2, 'a.mp3', 1, sizeBytes: 5000), _file(1, 'b.mp3', 7, sizeBytes: 5000)],
    rows: {'a.mp3': 'Sound 1', 'b.mp3': 'Sound 2'},
  ),
  (
    name: 'ids shifted, and an id lands on a file of the same length only',
    before: [
      [_file(1, 'a.mp3', 1, durationMs: 90000), _file(2, 'b.mp3', 2)],
    ],
    after: [_file(2, 'a.mp3', 1, durationMs: 90000), _file(1, 'b.mp3', 7, durationMs: 90000)],
    rows: {'a.mp3': 'Sound 1', 'b.mp3': 'Sound 2'},
  ),
  (
    name: 'two songs swapped names',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'b.mp3', 2)],
    ],
    after: [_file(1, 'b.mp3', 1), _file(2, 'a.mp3', 2)],
    rows: {'b.mp3': 'Sound 1', 'a.mp3': 'Sound 2'},
  ),
  (
    name: 'two songs of about the same length swapped names',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'b.mp3', 2, durationMs: 121000)],
    ],
    after: [_file(1, 'b.mp3', 1), _file(2, 'a.mp3', 2, durationMs: 121000)],
    rows: {'b.mp3': 'Sound 1', 'a.mp3': 'Sound 2'},
  ),
  (
    name: 'a deleted, then b of about the same length renamed to a',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'b.mp3', 2, durationMs: 120000)],
    ],
    after: [_file(2, 'a.mp3', 2, durationMs: 120000)],
    rows: {'a.mp3': 'Sound 2'},
  ),
  (
    name: 'the same, but the title does not say so: in doubt, the path',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'b.mp3', 2, durationMs: 121000)],
    ],
    after: [_file(2, 'a.mp3', 2, durationMs: 121000, title: 'Sound 1')],
    rows: {'a.mp3': 'Sound 1'},
  ),
  (
    name: 'a copy of b put over a, and all ids given out anew: b stays with its own file',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'b.mp3', 2, durationMs: 121000)],
    ],
    after: [_file(2, 'a.mp3', 2, durationMs: 121000), _file(1, 'b.mp3', 2, durationMs: 121000)],
    rows: {'a.mp3': 'Sound 1', 'b.mp3': 'Sound 2'},
  ),
  (
    name: 'ids shifted, songs of the same length, and one got new tags',
    before: [
      [_file(1, 'a.mp3', 1, durationMs: 90000), _file(2, 'b.mp3', 2, durationMs: 90000)],
    ],
    after: [
      _file(2, 'a.mp3', 1, durationMs: 90000, title: 'New title', sizeBytes: 1234567),
      _file(1, 'b.mp3', 2, durationMs: 90000),
    ],
    rows: {'a.mp3': 'Sound 1', 'b.mp3': 'Sound 2'},
  ),
  (
    name: 'three songs passed their names on',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'b.mp3', 2), _file(3, 'c.mp3', 3)],
    ],
    after: [_file(1, 'b.mp3', 1), _file(2, 'c.mp3', 2), _file(3, 'a.mp3', 3)],
    rows: {'b.mp3': 'Sound 1', 'c.mp3': 'Sound 2', 'a.mp3': 'Sound 3'},
  ),
  (
    name: 'a deleted, then b renamed to a',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'b.mp3', 2)],
    ],
    after: [_file(2, 'a.mp3', 2)],
    rows: {'a.mp3': 'Sound 2'},
  ),
  (
    name: 'the same, and the next scan after all ids changed (a missing row has the same path)',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'b.mp3', 2)],
      [_file(2, 'a.mp3', 2)],
    ],
    after: [_file(1, 'a.mp3', 2)],
    rows: {'a.mp3': 'Sound 2'},
  ),
  (
    name: 'renamed',
    before: [
      [_file(1, 'a.mp3', 1)],
    ],
    after: [_file(1, 'z.mp3', 1)],
    rows: {'z.mp3': 'Sound 1'},
  ),
  (
    name: 'moved',
    before: [
      [_file(1, 'a.mp3', 1)],
    ],
    after: [_file(1, 'a.mp3', 1, folder: 'Music/Other/')],
    rows: {'a.mp3': 'Sound 1'},
  ),
  (
    name: 'renamed, with new tags of another size but the same title',
    before: [
      [_file(1, 'a.mp3', 1)],
    ],
    after: [_file(1, 'z.mp3', 1, sizeBytes: 1234567)],
    rows: {'z.mp3': 'Sound 1'},
  ),
  (
    name: 'renamed, with a new title in a file of the same size',
    before: [
      [_file(1, 'a.mp3', 1)],
    ],
    after: [_file(1, 'z.mp3', 1, title: 'New title')],
    rows: {'z.mp3': 'Sound 1'},
  ),
  (
    name: 'renamed, with a new title and size: in doubt, a new row',
    before: [
      [_file(1, 'a.mp3', 1)],
    ],
    after: [_file(1, 'z.mp3', 1, title: 'New title', sizeBytes: 1234567)],
    rows: {'z.mp3': null},
  ),
  (
    name: 'another file with the id of a deleted one',
    before: [
      [_file(1, 'a.mp3', 1)],
    ],
    after: [_file(1, 'z.mp3', 5)],
    rows: {'z.mp3': null},
  ),
  (
    name: 'trimmed by another app: another size and length, same path and id',
    before: [
      [_file(1, 'a.mp3', 1)],
    ],
    after: [_file(1, 'a.mp3', 1, sizeBytes: 500000, durationMs: 50000)],
    rows: {'a.mp3': 'Sound 1'},
  ),
  (
    name: 'downloaded again',
    before: [
      [_file(1, 'a.mp3', 1)],
    ],
    after: [_file(7, 'a.mp3', 1, sizeBytes: 1200000)],
    rows: {'a.mp3': 'Sound 1'},
  ),
  (
    name: 'the same name in two folders, ids swapped',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'a.mp3', 2, folder: 'Music/Two/')],
    ],
    after: [
      _file(2, 'a.mp3', 1),
      _file(1, 'a.mp3', 2, folder: 'Music/Two/'),
    ],
    rows: {'Music/Test/a.mp3': 'Sound 1', 'Music/Two/a.mp3': 'Sound 2'},
  ),
  (
    name: 'the same folder and name on the phone and the card, ids swapped',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'a.mp3', 2, storage: _card)],
    ],
    after: [
      _file(2, 'a.mp3', 1),
      _file(1, 'a.mp3', 2, storage: _card),
    ],
    rows: {'emulated/0/Music/Test/a.mp3': 'Sound 1', '${_card}Music/Test/a.mp3': 'Sound 2'},
  ),
  (
    name: 'the card taken out and put back with new ids',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'b.mp3', 2, storage: _card)],
      [_file(1, 'a.mp3', 1)],
    ],
    after: [
      _file(1, 'a.mp3', 1),
      _file(8, 'b.mp3', 2, storage: _card),
    ],
    rows: {'a.mp3': 'Sound 1', 'b.mp3': 'Sound 2'},
  ),
  (
    name: 'the songs of a card on another card',
    before: [
      [_file(1, 'a.mp3', 1, storage: _card), _file(2, 'b.mp3', 2, storage: _card)],
    ],
    after: [
      _file(2, 'a.mp3', 1, storage: _otherCard),
      // The same name, another song.
      _file(1, 'b.mp3', 6, storage: _otherCard),
    ],
    rows: {'a.mp3': 'Sound 1', 'b.mp3': null},
  ),
  (
    name: 'Android has not read the file yet: no size or length',
    before: [
      [_file(1, 'a.mp3', 1), _file(2, 'b.mp3', 2)],
    ],
    after: [_file(2, 'a.mp3', 1, sizeBytes: 0, durationMs: 0), _file(1, 'b.mp3', 2)],
    rows: {'a.mp3': 'Sound 1', 'b.mp3': 'Sound 2'},
  ),
];

void main() {
  late AppDatabase db;
  late LibraryRepository repo;

  setUp(() {
    db = inMemoryDatabase();
    repo = LibraryRepository(db, FixedClock(DateTime(2026, 12, 22)).asClock);
  });
  tearDown(() => db.close());

  group('a scanned file finds the row with its own favourites and plays', () {
    for (final isReversed in [false, true]) {
      for (final (:name, :before, :after, :rows) in _cases) {
        test('$name${isReversed ? ' (scan in the other order)' : ''}', () async {
          await repo.applyScan(before.first);
          final titleByRow = {
            for (final song in await db.songQueries.allSongs()) song.id: song.title,
          };
          for (final scan in before.skip(1)) {
            await repo.applyScan(scan);
          }
          await repo.applyScan(isReversed ? after.reversed.toList() : after);

          final present = [
            for (final song in await db.songQueries.allSongs())
              if (!song.isMissing) song,
          ];
          expect(present, hasLength(after.length));
          for (final MapEntry(key: pathEnd, value: title) in rows.entries) {
            final song = present.singleWhere(
              (song) => song.path.endsWith('/$pathEnd') || song.path == pathEnd,
            );
            expect(titleByRow[song.id], title, reason: pathEnd);
          }

          final again = await repo.applyScan(after);
          expect(again.unchangedCount, after.length, reason: 'a second scan changes nothing');
          expect(again.addedCount + again.missingCount, 0);
        });
      }
    }
  });

  group('a length measured by Trim song', () {
    late int songId;

    /// Android takes 122 s for the song; the trim decoded 120 s.
    ScannedSong inAndroid(String name, {int? sizeBytes, int durationMs = 122243}) =>
        _file(1, name, 1, sizeBytes: sizeBytes, durationMs: durationMs);

    setUp(() async {
      await repo.applyScan([inAndroid('a.mp3'), _file(2, 'b.mp3', 2)]);
      songId = (await db.songQueries.allSongs()).first.id;
      await repo.updateSongRows({songId: const SongsCompanion(durationMs: Value(120000))});
    });

    Future<int> lengthMs() async => (await db.songQueries.songsByIds([songId])).single.durationMs;

    test('stays while the file is unchanged', () async {
      final files = [inAndroid('a.mp3'), _file(2, 'b.mp3', 2)];
      // The first scan notes Android's guess beside it.
      await repo.applyScan(files);
      expect((await repo.applyScan(files)).unchangedCount, 2);
      expect(await lengthMs(), 120000);
    });

    test('goes when the file changes', () async {
      await repo.applyScan([inAndroid('a.mp3', sizeBytes: 9, durationMs: 121000)]);
      expect(await lengthMs(), 121000);
    });

    test('does not keep the song from its row when two songs swap names', () async {
      await repo.applyScan([inAndroid('b.mp3'), _file(2, 'a.mp3', 2)]);
      final song = (await db.songQueries.songsByIds([songId])).single;
      expect((song.fileName, song.title, song.durationMs), ('b.mp3', 'Sound 1', 120000));
    });
  });

  group('another song under the same file name', () {
    late int songId;

    Future<void> seedOldSong() async {
      await repo.applyScan([_file(1, 'audio.mp3', 1)]);
      songId = (await db.songQueries.allSongs()).single.id;
      await seedAnalysis(db, songId, embedding: axisEmbedding(0, Random(1)), bpm: 60);
      final now = DateTime(2026, 12, 1);
      await db
          .into(db.songChordResults)
          .insert(
            SongChordResultsCompanion.insert(
              songId: songId,
              model: ChordModel.values.first,
              modelVersion: 1,
              songDurationMs: 120000,
              chordsJson: '{}',
              analysedAt: now,
            ),
          );
      await db
          .into(db.labelFixes)
          .insert(
            LabelFixesCompanion.insert(
              songId: Value(songId),
              field: LabelField.values.first,
              action: LabelFixAction.set,
              value: const Value('x'),
              createdAt: now,
            ),
          );
      await db.favouriteQueries.addFavourite(songId, now);
      await db.favouriteQueries.setRating(songId, 5, now);
      await seedPlay(db, songId, now);
    }

    Future<({int analysed, int chords, int fixes, int userData})> kept() async => (
      analysed: (await db.select(db.songAnalysis).get()).length,
      chords: (await db.select(db.songChordResults).get()).length,
      fixes: (await db.select(db.labelFixes).get()).length,
      userData:
          (await db.select(db.favourites).get()).length +
          (await db.select(db.ratings).get()).length +
          (await db.select(db.playEvents).get()).length,
    );

    setUp(seedOldSong);

    test('is analysed again; favourite, stars and plays stay', () async {
      await repo.applyScan([_file(2, 'audio.mp3', 5)]);
      expect((await db.songQueries.allSongs()).single.id, songId);
      expect(await kept(), (analysed: 0, chords: 0, fixes: 0, userData: 3));
      expect(await db.analysisQueries.presentMediaStoreIdsWithoutAnalysis(), [2]);
    });

    test('with the same title keeps the tag corrections', () async {
      await repo.applyScan([_file(2, 'audio.mp3', 5, title: 'Sound 1')]);
      expect(await kept(), (analysed: 0, chords: 0, fixes: 1, userData: 3));
    });

    for (final (name, file) in [
      ('new tags', _file(1, 'audio.mp3', 1, title: 'New title', sizeBytes: 1234567)),
      (
        'a new download, a second longer',
        _file(2, 'audio.mp3', 1, sizeBytes: 9, durationMs: 121000),
      ),
      ('a length not read yet', _file(1, 'audio.mp3', 1, sizeBytes: 9, durationMs: 0)),
      ('another length for the same size', _file(1, 'audio.mp3', 1, durationMs: 150000)),
    ]) {
      test('$name: the same song keeps everything', () async {
        await repo.applyScan([file]);
        expect(await kept(), (analysed: 1, chords: 1, fixes: 1, userData: 3));
      });
    }
  });
}
