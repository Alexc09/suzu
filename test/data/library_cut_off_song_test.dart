import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/platform/models.dart' show ChordModel;

import 'test_kit.dart';

/// Song 1 has imported tags, saved chords and a tag correction. What a scan does to them when its
/// file is cut off (the app died while it wrote the song) or not read by Android yet.
void main() {
  late AppDatabase db;
  late LibraryRepository library;
  late int id;

  final whole = scannedSong(1);
  final other = scannedSong(1, title: 'Other', durationMs: 300000, sizeBytes: 9000000);

  setUp(() async {
    db = inMemoryDatabase();
    final container = dataTestContainer(db);
    addTearDown(db.close);
    addTearDown(container.dispose);
    library = container.read(libraryRepositoryProvider);
    id = (await seedSongs(db, [whole])).single;
    await db
        .into(db.songAnalysis)
        .insert(
          SongAnalysisCompanion.insert(
            songId: Value(id),
            source: AnalysisSource.imported,
            hasVocals: true,
            voiceProbability: 1,
            danceability: .5,
            moodHappy: .5,
            moodSad: .5,
            moodRelaxed: .5,
            moodAggressive: .5,
            embedding: Uint8List(4),
            analysedAt: DateTime(2026),
            bpm: const Value(120),
            loudnessLufs: const Value(-9),
          ),
        );
    await db.chordQueries.save(
      SongChordResultsCompanion.insert(
        songId: id,
        model: ChordModel.fast,
        modelVersion: 1,
        songDurationMs: whole.durationMs,
        chordsJson: '{}',
        analysedAt: DateTime(2026),
      ),
    );
    await db
        .into(db.labelFixes)
        .insert(
          LabelFixesCompanion.insert(
            songId: Value(id),
            field: LabelField.bpm,
            action: LabelFixAction.set,
            value: const Value('90'),
            createdAt: DateTime(2026),
          ),
        );
  });

  Future<Song> row() async => (await library.songsByIds([id])).single;

  /// The number of analyses, chords and corrections, and the loudness.
  Future<(int, int, int, double?)> kept() async {
    final analyses = await db.select(db.songAnalysis).get();
    return (
      analyses.length,
      (await db.select(db.songChordResults).get()).length,
      (await db.select(db.labelFixes).get()).length,
      analyses.firstOrNull?.loudnessLufs,
    );
  }

  const everything = (1, 1, 1, -9.0);
  const nothing = (0, 0, 0, null);

  for (final (name, cutOff) in [
    ('shorter', scannedSong(1, durationMs: 60000, sizeBytes: 1200000)),
    ('without its title', scannedSong(1, title: 'song 1', durationMs: 60000, sizeBytes: 1200000)),
    ('that Android can’t read', scannedSong(1, title: 'song 1', durationMs: 0, sizeBytes: 9)),
    (
      'with a new media store id',
      scannedSong(7, fileName: 'song 1.mp3', durationMs: 60000, sizeBytes: 9),
    ),
  ]) {
    test('a cut-off file $name: after it is put back everything is as before', () async {
      final before = await row();
      await library.applyScan([cutOff], cutOffPaths: {cutOff.path});
      await library.applyScan([cutOff], cutOffPaths: {cutOff.path});
      expect(await kept(), everything);
      expect((await row()).durationMs, before.durationMs);
      await library.applyScan([whole]);
      expect(await kept(), everything);
      expect(await row(), before);
    });
  }

  test('a cut-off file that stays is another song once the note is gone', () async {
    final cutOff = scannedSong(1, title: 'song 1', durationMs: 60000, sizeBytes: 1200000);
    await library.applyScan([cutOff], cutOffPaths: {cutOff.path});
    await library.applyScan([cutOff]);
    expect(await kept(), nothing);
    expect((await row()).durationMs, 60000);
  });

  test('while Kotlin can’t say which files are cut off, nothing is deleted', () async {
    await library.applyScan([other], cutOffPaths: null);
    expect(await kept(), everything);
    await library.applyScan([other]);
    expect(await kept(), nothing);
    expect((await row()).title, 'Other');
  });

  for (final (name, unread) in [
    ('length', scannedSong(1, title: 'song 1', durationMs: 0, sizeBytes: 9000000)),
    ('size', scannedSong(1, title: 'song 1', durationMs: 300000, sizeBytes: 0)),
    ('length and size', scannedSong(1, title: 'song 1', durationMs: 0, sizeBytes: 0)),
  ]) {
    test('another song, first seen without its $name, is analysed again', () async {
      await library.applyScan([unread]);
      expect(await kept(), everything);
      await library.applyScan([other]);
      expect(await kept(), nothing);
    });

    test('the same song, once seen without its $name, keeps everything', () async {
      final before = await row();
      await library.applyScan([unread]);
      await library.applyScan([whole]);
      expect(await kept(), everything);
      expect(await row(), before);
    });
  }
}
