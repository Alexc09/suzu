import 'dart:async';
import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/analysis/analysis_job_controller.dart';
import 'package:music_player/app/analysis/analysis_wiring.dart';
import 'package:music_player/app/trim/song_trim_steps.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/analysis/phone_analysis_writer.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/features/now_playing/chords/chord_analysis_controller.dart';
import 'package:music_player/platform/fake_analysis_job_service.dart';
import 'package:music_player/platform/fake_chord_service.dart';
import 'package:music_player/platform/fake_library_chords_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/trim_service.dart';

import '../data/test_kit.dart';
import 'analysis_job_controller_test.dart' show phoneResult;

/// Waits before each write when [gate] is set.
class _SlowWriter extends PhoneAnalysisWriter {
  _SlowWriter(super.db, super.clock);

  Completer<void>? gate;
  bool isWriting = false;

  @override
  Future<PhoneAnalysisWriteReport> write(List<PhoneAnalysis> analysed) async {
    isWriting = true;
    await gate?.future;
    return super.write(analysed);
  }
}

/// The analysis job, wired as in the app, when song files change: a scan finds another file, or a
/// song is trimmed.
void main() {
  late AppDatabase db;
  late FakeAnalysisJobService job;
  late FakeSongRescueService rescue;
  late FakeSoundService sound;
  late FakeChordService chords;
  late ProviderContainer container;
  late AnalysisJobController controller;
  late _SlowWriter writer;

  const wholeSong = SongExtras(
    languageVersion: 1,
    languageCode: 'ja',
    languageProbability: 1,
    tempoKeyVersion: 1,
    bpm: 90,
    bpmConfidence: 5,
    musicalKey: 'A minor',
    keyStrength: .8,
    loudnessVersion: 1,
    loudnessLufs: -20,
  );
  const trimmed = TrimOutcome(durationMs: 60000, sizeBytes: 1200000, dateModifiedSec: 1700000100);
  final replaced = scannedSong(1, title: 'Other', durationMs: 90000, sizeBytes: 2000000);

  setUp(() async {
    db = inMemoryDatabase();
    job = FakeAnalysisJobService(isCharging: true)
      ..versions = const AnalysisPartVersions(language: 1, tempoKey: 1, loudness: 1);
    rescue = FakeSongRescueService();
    sound = FakeSoundService();
    chords = FakeChordService();
    writer = _SlowWriter(db, FixedClock(DateTime(2026, 12, 5)).asClock);
    controller = AnalysisJobController(
      service: job,
      writer: writer,
      queries: db.analysisQueries,
      presentSongCount: db.songQueries.presentSongCount,
      saveBatchSongCount: 20,
      onResultsSaved: ({required isSoundDataChanged}) {},
      cutOffSongIds: () async => {for (final song in rescue.broken) song.mediaStoreId},
    );
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        playerServiceProvider.overrideWithValue(FakePlayerService()),
        soundServiceProvider.overrideWithValue(sound),
        chordServiceProvider.overrideWithValue(chords),
        libraryChordsServiceProvider.overrideWithValue(FakeLibraryChordsService()),
        analysisJobControllerProvider.overrideWithValue(controller),
        ...analysisOverrides(),
      ],
    );
  });
  tearDown(() async {
    await controller.dispose();
    container.dispose();
    await db.close();
  });

  Future<void> settle() => pumpEventQueue(times: 50);
  LibraryRepository library() => container.read(libraryRepositoryProvider);

  /// Starts the job with [count] songs waiting.
  Future<List<int>> start({int count = 2}) async {
    final ids = await seedSongs(db, [for (var id = 1; id <= count; id++) scannedSong(id)]);
    for (var id = 1; id <= count; id++) {
      job.results[id] = phoneResult('Pop---K-pop');
      job.extras[id] = wholeSong;
    }
    await controller.start();
    await controller.apply(AnalysisWish.now);
    return ids;
  }

  /// Two songs that are analysed already: then the first result waits for a second one.
  final analysed = [scannedSong(8), scannedSong(9)];
  Future<List<int>> startAfterTwoSongs() async {
    for (final id in await seedSongs(db, analysed)) {
      await seedAnalysis(db, id, embedding: axisEmbedding(0, Random(1)));
    }
    return start();
  }

  /// What the songs table's change does in the app, then every song that waits.
  Future<void> analyseTheRest() async {
    await controller.songsChanged();
    while (job.finishNext() != null) {}
    await settle();
  }

  test('a damaged file that is replaced by a good one is analysed', () async {
    final ids = await start();
    job.results.remove(1);
    job
      ..finishNext()
      ..finishNext();
    await settle();
    expect(job.failed, {1});
    expect(controller.current.analysedCount, 2);

    job.results[1] = phoneResult('Rock---Indie Rock');
    await library().applyScan([replaced, scannedSong(2)]);
    expect(job.failed, isEmpty);
    await analyseTheRest();
    expect((await db.analysisQueries.analysisFor(ids[0]))?.style1, 'Rock---Indie Rock');
  });

  test('a changed file that fails again stays failed', () async {
    await start();
    job.results.remove(1);
    job
      ..finishNext()
      ..finishNext();
    await settle();
    await library().applyScan([replaced, scannedSong(2)]);
    await analyseTheRest();
    expect(job.failed, {1});
    await library().applyScan([replaced, scannedSong(2)]);
    await controller.songsChanged();
    expect(job.failed, {1});
    expect(job.pending, isEmpty);
  });

  test('a part that failed is tried again when only the size changed', () async {
    await start(count: 1);
    job.extras[1] = const SongExtras(
      languageVersion: 1,
      languageCode: 'ja',
      languageProbability: 1,
    );
    job.finishNext();
    await settle();
    expect(job.failedParts[1], {FillInPart.tempoKey, FillInPart.loudness});
    await library().applyScan([scannedSong(1, sizeBytes: 4000100)]);
    await controller.songsChanged();
    expect(job.fillIns[1], {FillInPart.tempoKey, FillInPart.loudness});
  });

  for (final isTrimmedFirst in [true, false]) {
    test('a song trimmed ${isTrimmedFirst ? 'before' : 'after'} its result is saved is measured '
        'again', () async {
      final ids = await startAfterTwoSongs();
      job.finishNext();
      if (!isTrimmedFirst) job.finishNext();
      await settle();
      expect(await db.analysisQueries.analysisFor(ids[0]), isTrimmedFirst ? isNull : isNotNull);

      // The job gives the player each loudness as soon as it is measured.
      sound.measuredLoudness[1] = -20;
      await container.read(songTrimStepsProvider).afterTrim(ids[0], trimmed);
      expect(job.waitingResults, isEmpty);
      expect(sound.measuredLoudness.containsKey(1), isFalse);
      job.extras[1] = const SongExtras(
        tempoKeyVersion: 1,
        bpm: 120,
        bpmConfidence: 5,
        loudnessVersion: 1,
        loudnessLufs: -9,
      );
      await analyseTheRest();
      final row = (await db.analysisQueries.analysisFor(ids[0]))!;
      expect((row.bpm, row.loudnessLufs), (120, -9));
    });
  }

  test('chords the user asked for go on after a trim and are saved for the new length', () async {
    final ids = await seedSongs(db, [scannedSong(1), scannedSong(2)]);
    final jobs = container.read(chordAnalysisProvider.notifier);
    for (final id in ids) {
      await jobs.analyse(id, ChordModel.detailed);
    }
    chords.sendProgress(ids[0], .6, model: ChordModel.detailed);
    await container.read(songTrimStepsProvider).afterTrim(ids[0], trimmed);
    // The phone has begun again.
    chords.sendProgress(ids[0], .1, model: ChordModel.detailed);
    final job = (songId: ids[0], model: ChordModel.detailed);
    expect((container.read(chordAnalysisProvider)[job]! as ChordJobRunning).progress, .1);
    const result = SongChords(model: ChordModel.detailed, chords: []);
    chords
      ..finish(ids[0], result)
      ..finish(ids[1], result);
    await settle();
    final saved = await db.select(db.songChordResults).get();
    expect(
      {for (final row in saved) row.songId: row.songDurationMs},
      {ids[0]: trimmed.durationMs, ids[1]: scannedSong(2).durationMs},
    );
  });

  test('a result that waits while its song is replaced is not saved for the new song', () async {
    final ids = await startAfterTwoSongs();
    job.finishNext();
    await settle();
    expect(job.waitingResults, isNotEmpty);
    await library().applyScan([replaced, scannedSong(2), ...analysed]);
    expect(job.waitingResults, isEmpty);
    job.results[1] = phoneResult('Rock---Indie Rock');
    await analyseTheRest();
    expect((await db.analysisQueries.analysisFor(ids[0]))?.style1, 'Rock---Indie Rock');
  });

  test('a result on its way into the database is not left on the new song', () async {
    final ids = await start(count: 1);
    final gate = writer.gate = Completer<void>();
    job.finishNext();
    await settle();
    expect(writer.isWriting, isTrue);
    final scan = library().applyScan([replaced]);
    await settle();
    gate.complete();
    await scan;
    await settle();
    expect(await db.analysisQueries.analysisFor(ids[0]), isNull);
  });

  test('a waiting result is not saved for another song that got its media store id', () async {
    final ids = await startAfterTwoSongs();
    job.finishNext();
    await settle();
    expect(job.waitingResults, isNotEmpty);
    // Android numbered the songs again: song 2 has the id of song 1.
    await library().applyScan([
      scannedSong(2, fileName: 'song 1.mp3', title: 'Song 1'),
      scannedSong(1, fileName: 'song 2.mp3', title: 'Song 2'),
      ...analysed,
    ]);
    expect(job.waitingResults, isEmpty);
    expect(await db.analysisQueries.analysisFor(ids[1]), isNull);
  });

  for (final fails in [false, true]) {
    test('songs with tags count as analysed while their length is measured'
        '${fails ? ', also when that fails' : ''}', () async {
      await start(count: 4);
      while (job.finishNext() != null) {}
      await settle();
      await (db.update(db.songs)..where((song) => song.mediaStoreId.isIn([1, 2]))).write(
        const SongsCompanion(durationMs: Value(0)),
      );
      if (fails) [1, 2].forEach(job.results.remove);
      final seen = <AnalysisProgress>[];
      final progress = controller.watchProgress().listen(seen.add);
      addTearDown(progress.cancel);

      await controller.songsChanged();
      expect(job.pending, [1, 2]);
      await controller.pause();
      await settle();
      expect(controller.current.isPausedByUser, isTrue);
      await controller.resume();
      job.finishNext();
      await settle();
      await controller.songsChanged();
      expect(job.pending, [2]);
      await analyseTheRest();
      expect(job.pending, isEmpty);

      expect({for (final now in seen) (now.analysedCount, now.songCount)}, {(4, 4)});
      final songs = await db.songQueries.allSongs();
      expect(songs.where((song) => song.durationMs == 0), hasLength(fails ? 2 : 0));
    });
  }

  test('"Re-analyse library" counts every song as not analysed until it is done', () async {
    await start(count: 3);
    while (job.finishNext() != null) {}
    await settle();
    await controller.reanalyseAll();
    expect(controller.current.analysedCount, 0);
    expect(controller.current.activity, AnalysisActivity.running);
  });

  test(
    'another song without a length in Android is analysed again, once, which measures it',
    () async {
      final ids = await start(count: 1);
      job.finishNext();
      await settle();
      await library().applyScan([
        scannedSong(1, title: 'Other', durationMs: 0, sizeBytes: 9, hasNoLength: true),
      ]);
      Future<int> lengthMs() async => (await library().songsByIds(ids)).single.durationMs;
      expect(await lengthMs(), 0);

      job.results[1] = phoneResult('Rock---Indie Rock');
      await analyseTheRest();
      expect(await lengthMs(), job.results[1]!.timings.audioDuration.inMilliseconds);
      expect((await db.analysisQueries.analysisFor(ids[0]))?.style1, 'Rock---Indie Rock');
      await controller.songsChanged();
      expect(job.pending, isEmpty);
    },
  );

  test('a cut-off song gets no result and is not queued until it is put back', () async {
    final ids = await start(count: 1);
    rescue.broken.add((mediaStoreId: 1, fileName: 'song 1.mp3', path: scannedSong(1).path));
    job.finishNext();
    await settle();
    expect(await db.analysisQueries.analysisFor(ids[0]), isNull);
    await controller.songsChanged();
    expect(job.pending, isEmpty);
    expect(job.waitingResults, isEmpty);

    rescue.broken.clear();
    final controls = container.read(analysisControlsProvider);
    await controls.songFilesChanged([1], isSoundSame: false);
    await controls.queueSongs();
    expect(job.pending, [1]);
  });

  test('failed songs that are gone, or have tags, do not count as analysed', () async {
    await start(count: 4);
    job.results
      ..remove(1)
      ..remove(2);
    for (var i = 0; i < 4; i++) {
      job.finishNext();
    }
    await settle();
    expect((controller.current.analysedCount, controller.current.songCount), (4, 4));
    // A new analysis of a song with tags fails: it is one song, not two.
    job.failed.add(3);

    await controller.apply(AnalysisWish.notNow);
    await library().applyScan([for (var id = 3; id <= 6; id++) scannedSong(id)]);
    await controller.songsChanged();
    expect(
      controller.current,
      const AnalysisProgress(activity: AnalysisActivity.notRunning, analysedCount: 2, songCount: 4),
    );
  });
}
