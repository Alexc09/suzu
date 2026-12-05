import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/analysis/analysis_job_controller.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/analysis/phone_analysis_writer.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/platform/fake_analysis_job_service.dart';
import 'package:music_player/platform/models.dart';

import '../data/test_kit.dart';

SongAnalysisResult phoneResult(String topStyle) => SongAnalysisResult(
  embeddingBytes: Uint8List(1280 * 4),
  styles: [
    AnalysedStyle(topStyle, 0.5),
    const AnalysedStyle('Rock---Indie Rock', 0.2),
  ],
  hasVocals: true,
  voiceProbability: 0.8,
  danceability: 0.2,
  moodHappy: 0.3,
  moodSad: 0.4,
  moodRelaxed: 0.5,
  moodAggressive: 0.6,
  party: 0.1,
  acoustic: 0.9,
  electronic: 0.1,
  instrumentScores: const {'piano': 0.97, 'drums': 0.2},
  timings: const AnalysisTimings(
    sampleRate: 44100,
    audioDuration: Duration(minutes: 4),
    patchCount: 241,
    modelLoad: Duration.zero,
    decode: Duration(seconds: 6),
    resampleAndMel: Duration(milliseconds: 300),
    effnet: Duration(seconds: 1),
    heads: Duration(milliseconds: 10),
  ),
);

void main() {
  late AppDatabase db;
  late FakeAnalysisJobService job;
  late int savedBatches;
  late List<int> songIds;

  const batchSize = 3;

  AnalysisJobController controller() => AnalysisJobController(
    service: job,
    writer: PhoneAnalysisWriter(db, FixedClock(DateTime(2026, 12, 5)).asClock),
    queries: db.analysisQueries,
    presentSongCount: db.songQueries.presentSongCount,
    saveBatchSongCount: batchSize,
    onResultsSaved: () => savedBatches++,
  );

  Future<void> settle() => pumpEventQueue(times: 50);

  Future<int> phoneRows() async =>
      (await db.analysisQueries.songIdsWithSource(AnalysisSource.phone)).length;

  setUp(() async {
    db = inMemoryDatabase();
    job = FakeAnalysisJobService();
    savedBatches = 0;
    songIds = await seedSongs(db, [
      for (var id = 101; id <= 108; id++) scannedSong(id),
    ]);
    for (var id = 101; id <= 108; id++) {
      job.results[id] = phoneResult('Pop---K-pop');
    }
  });

  tearDown(() => db.close());

  test(
    'starting queues only songs without tags; imported songs are skipped',
    () async {
      await seedAnalysis(
        db,
        songIds[0],
        embedding: axisEmbedding(0, Random(1)),
      );
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      expect(job.pending, [102, 103, 104, 105, 106, 107, 108]);
      expect(job.onlyWhileCharging, isFalse);
      expect(
        c.current,
        const AnalysisProgress(
          activity: AnalysisActivity.running,
          analysedCount: 1,
          songCount: 8,
        ),
      );
      await c.dispose();
    },
  );

  test(
    'results are saved in batches, not per song, with source phone',
    () async {
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      job.finishNext();
      job.finishNext();
      await settle();
      expect(await phoneRows(), 0, reason: 'fewer than a batch waits');
      expect(
        c.current.analysedCount,
        2,
        reason: 'the count still moves per song',
      );
      job.finishNext();
      await settle();
      expect(await phoneRows(), 3);
      expect(savedBatches, 1);
      expect(job.takeCalls, everyElement(batchSize));
      final row = (await db.analysisQueries.analysisFor(songIds[0]))!;
      expect(row.source, AnalysisSource.phone);
      expect(row.languageCode, isNull);
      expect(row.bpm, isNull);
      expect(row.musicalKey, isNull);
      expect(row.soundAcoustic, 0.9);
      expect(row.instrumentScoresJson, contains('piano'));
      await c.dispose();
    },
  );

  test(
    'the last part batch is saved when the run ends; a failed song counts as done',
    () async {
      job.results.remove(108);
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      while (job.finishNext() != null) {}
      await settle();
      expect(await phoneRows(), 7);
      expect(job.failed, {108});
      expect(
        c.current,
        const AnalysisProgress(
          activity: AnalysisActivity.done,
          analysedCount: 8,
          songCount: 8,
        ),
      );
      await c.dispose();
    },
  );

  test('only while charging waits, then runs when the phone charges', () async {
    final c = controller();
    await c.start();
    await c.apply(AnalysisWish.onlyWhileCharging);
    expect(c.current.activity, AnalysisActivity.waitingForCharging);
    expect(job.finishNext(), isNull);
    job.setCharging(true);
    await settle();
    expect(c.current.activity, AnalysisActivity.running);
    await c.apply(AnalysisWish.now);
    job.setCharging(false);
    await settle();
    expect(
      c.current.activity,
      AnalysisActivity.running,
      reason: '"Start now" ignores charging',
    );
    await c.dispose();
  });

  test('pause stops the job and saves what waits; resume goes on', () async {
    final c = controller();
    await c.start();
    await c.apply(AnalysisWish.now);
    job.finishNext();
    await c.pause();
    await settle();
    expect(job.finishNext(), isNull);
    expect(
      c.current,
      const AnalysisProgress(
        activity: AnalysisActivity.notRunning,
        analysedCount: 1,
        songCount: 8,
        isPausedByUser: true,
      ),
    );
    expect(await phoneRows(), 1, reason: 'a stopped job saves its part batch');
    await c.resume();
    await settle();
    expect(c.current.activity, AnalysisActivity.running);
    expect(job.finishNext(), 102);
    await c.dispose();
  });

  test('"Not now" cancels; left-over songs show as not running', () async {
    final c = controller();
    await c.start();
    await c.apply(AnalysisWish.now);
    job.finishNext();
    await c.apply(AnalysisWish.notNow);
    await settle();
    expect(job.pending, isEmpty);
    expect(
      c.current,
      const AnalysisProgress(
        activity: AnalysisActivity.notRunning,
        analysedCount: 1,
        songCount: 8,
      ),
    );
    await c.apply(AnalysisWish.aiOff);
    expect(c.current, AnalysisProgress.done);
    await c.dispose();
  });

  test(
    'after a restart, results that waited are saved and the run goes on',
    () async {
      final first = controller();
      await first.start();
      await first.apply(AnalysisWish.now);
      job.finishNext();
      await first.dispose();
      // The app is closed; the job goes on in the background.
      job.finishNext();
      expect(await phoneRows(), 0);

      final second = controller();
      await second.start();
      await settle();
      expect(await phoneRows(), 2);
      await second.apply(AnalysisWish.now);
      expect(job.pending, [
        103,
        104,
        105,
        106,
        107,
        108,
      ], reason: 'nothing queued twice');
      expect(second.current.analysedCount, 2);
      await second.dispose();
    },
  );

  test('new songs from a rescan join the run', () async {
    final c = controller();
    await c.start();
    await c.apply(AnalysisWish.onlyWhileCharging);
    await seedSongs(db, [scannedSong(109)]);
    await c.songsChanged();
    expect(job.pending.last, 109);
    expect(job.onlyWhileCharging, isTrue);
    expect(c.current.songCount, 9);
    await c.dispose();
  });
}
