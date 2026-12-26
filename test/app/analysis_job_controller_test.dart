import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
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
  styles: [AnalysedStyle(topStyle, 0.5), const AnalysedStyle('Rock---Indie Rock', 0.2)],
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

/// Tags from a broken decode: every embedding value and score is NaN.
SongAnalysisResult nanResult() {
  final good = phoneResult('Blues---Boogie Woogie');
  return SongAnalysisResult(
    embeddingBytes: Float32List.fromList(List.filled(1280, double.nan)).buffer.asUint8List(),
    styles: const [AnalysedStyle('Blues---Boogie Woogie', double.nan)],
    hasVocals: false,
    voiceProbability: double.nan,
    danceability: double.nan,
    moodHappy: double.nan,
    moodSad: double.nan,
    moodRelaxed: double.nan,
    moodAggressive: double.nan,
    party: double.nan,
    acoustic: double.nan,
    electronic: double.nan,
    instrumentScores: const {'piano': double.nan},
    timings: good.timings,
  );
}

/// Throws on its first [failures] writes, like a database error.
class _FailingWriter extends PhoneAnalysisWriter {
  _FailingWriter(super.db, super.clock, {required this.failures});

  int failures;

  @override
  Future<PhoneAnalysisWriteReport> write(List<PhoneAnalysis> analysed) {
    if (failures > 0) {
      failures--;
      throw StateError('disk full');
    }
    return super.write(analysed);
  }
}

/// Its first [failures] starts throw, like an error of the bridge to Android.
class _FailingStartService extends FakeAnalysisJobService {
  int failures = 1;

  @override
  Future<void> start(List<int> mediaStoreIds, {required bool onlyWhileCharging}) async {
    if (failures > 0) {
      failures--;
      throw StateError('no answer from Android');
    }
    await super.start(mediaStoreIds, onlyWhileCharging: onlyWhileCharging);
  }
}

/// Android can't note the job: the storage is full.
class _FullPhoneService extends FakeAnalysisJobService {
  @override
  Future<void> start(List<int> mediaStoreIds, {required bool onlyWhileCharging}) =>
      Future.error(PlatformException(code: 'SQLiteFullException'));
}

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
    onResultsSaved: ({required isSoundDataChanged}) => savedBatches++,
  );

  Future<void> settle() => pumpEventQueue(times: 50);

  Future<int> phoneRows() async =>
      (await db.analysisQueries.songIdsWithSource(AnalysisSource.phone)).length;

  setUp(() async {
    db = inMemoryDatabase();
    job = FakeAnalysisJobService();
    savedBatches = 0;
    songIds = await seedSongs(db, [for (var id = 101; id <= 108; id++) scannedSong(id)]);
    for (var id = 101; id <= 108; id++) {
      job.results[id] = phoneResult('Pop---K-pop');
    }
  });

  tearDown(() => db.close());

  test('starting queues only songs without tags; imported songs are skipped', () async {
    await seedAnalysis(db, songIds[0], embedding: axisEmbedding(0, Random(1)));
    final c = controller();
    await c.start();
    await c.apply(AnalysisWish.now);
    expect(job.pending, [102, 103, 104, 105, 106, 107, 108]);
    expect(job.onlyWhileCharging, isFalse);
    expect(
      c.current,
      const AnalysisProgress(activity: AnalysisActivity.running, analysedCount: 1, songCount: 8),
    );
    await c.dispose();
  });

  test('one failed call tells its caller, and the next calls still run', () async {
    job = _FailingStartService();
    final c = controller();
    await c.start();
    await expectLater(c.apply(AnalysisWish.now), throwsStateError);

    await c.songsChanged();
    expect(job.pending, [101, 102, 103, 104, 105, 106, 107, 108]);
    await c.apply(AnalysisWish.notNow);
    expect(job.pending, isEmpty);
    await c.dispose();
  });

  test(
    'on a full phone the job can not start: the caller goes on, and the count is right',
    () async {
      await seedAnalysis(db, songIds[0], embedding: axisEmbedding(0, Random(1)));
      job = _FullPhoneService();
      final c = controller();
      await c.start();

      await c.apply(AnalysisWish.now);

      expect(job.pending, isEmpty);
      expect((c.current.analysedCount, c.current.songCount), (1, 8));
      await c.dispose();
    },
  );

  test('a call asked for while another one fails still runs', () async {
    job = _FailingStartService();
    final c = controller();
    await c.start();
    final failing = expectLater(c.apply(AnalysisWish.now), throwsStateError);
    final next = c.apply(AnalysisWish.now);
    await failing;
    await next;
    expect(job.pending, hasLength(8));
    await c.dispose();
  });

  test('the time left shows only while songs without tags are analysed', () async {
    job.minutesLeft = 45;
    job.isCharging = true;
    final c = controller();
    await c.start();
    await c.apply(AnalysisWish.onlyWhileCharging);
    await settle();
    expect(c.current.minutesLeft, 45);
    job.setCharging(false);
    await settle();
    expect(c.current.activity, AnalysisActivity.waitingForCharging);
    expect(c.current.minutesLeft, isNull);
    job.setCharging(true);
    await c.pause();
    await settle();
    expect(c.current.isPausedByUser, isTrue);
    expect(c.current.minutesLeft, isNull);
    await c.resume();
    while (job.finishNext() != null) {}
    await settle();
    expect(c.current.activity, AnalysisActivity.done);
    expect(c.current.minutesLeft, isNull);
    await c.dispose();
  });

  test('songs a restored backup gave tags leave the queue; the others and a pause stay', () async {
    job.versions = const AnalysisPartVersions(language: 0, tempoKey: 0, loudness: 1);
    final c = controller();
    await c.start();
    await c.apply(AnalysisWish.now);
    await c.pause();
    for (final id in songIds.take(6)) {
      await seedAnalysis(db, id, embedding: axisEmbedding(0, Random(1)));
    }

    await c.resultsRestored([for (var id = 101; id <= 106; id++) id]);

    // Their loudness was not measured yet, so only that is left to do for them.
    expect(job.pending, [107, 108, 101, 102, 103, 104, 105, 106]);
    expect(job.fillIns.keys, [101, 102, 103, 104, 105, 106]);
    expect(job.totalCount, 2);
    expect(job.isPaused, isTrue);
    expect(savedBatches, 1);
    expect(c.current.analysedCount, 6);
    await c.dispose();
  });

  test('a run that started before the first scan finished counting shows the real song count '
      '(R1-A05)', () async {
    var isScanDone = false;
    final c = AnalysisJobController(
      service: job,
      writer: PhoneAnalysisWriter(db, FixedClock(DateTime(2026, 12, 5)).asClock),
      queries: db.analysisQueries,
      presentSongCount: () async => isScanDone ? db.songQueries.presentSongCount() : 0,
      saveBatchSongCount: batchSize,
      onResultsSaved: ({required isSoundDataChanged}) => savedBatches++,
    );
    await c.start();
    isScanDone = true;
    // The job got the songs (from Kotlin's own count) after the app counted none.
    await job.start(songIds, onlyWhileCharging: false);
    await settle();
    expect(
      c.current,
      const AnalysisProgress(activity: AnalysisActivity.running, analysedCount: 0, songCount: 8),
    );
    await c.dispose();
  });

  test('the job gets the library song count Home uses, so the notification matches Home '
      '(R2-F10)', () async {
    final c = controller();
    await c.start();
    expect(job.librarySongCount, 8);
    await seedSongs(db, [scannedSong(109)]);
    await c.songsChanged();
    expect(job.librarySongCount, 9);
    await c.dispose();
  });

  test('results are saved in batches, not per song, with source phone', () async {
    final c = controller();
    await c.start();
    await c.apply(AnalysisWish.now);
    final saved = <int>[];
    for (var done = 1; done <= 7; done++) {
      job.finishNext();
      await settle();
      saved.add(await phoneRows());
      expect(c.current.analysedCount, done, reason: 'the count still moves per song');
    }
    expect(saved, [1, 2, 2, 4, 4, 4, 7], reason: 'the first songs at once, then up to a batch');
    expect(savedBatches, 4);
    expect(job.takeCalls, everyElement(batchSize));
    final row = (await db.analysisQueries.analysisFor(songIds[0]))!;
    expect(row.source, AnalysisSource.phone);
    expect(row.languageCode, isNull);
    expect(row.bpm, isNull);
    expect(row.musicalKey, isNull);
    expect(row.soundAcoustic, 0.9);
    expect(row.instrumentScoresJson, contains('piano'));
    await c.dispose();
  });

  test('the last part batch is saved when the run ends; a failed song counts as done', () async {
    job.results.remove(108);
    final c = controller();
    final failed = <Set<int>>[];
    final listening = c.watchFailedSongs().listen(failed.add);
    await c.start();
    await c.apply(AnalysisWish.now);
    while (job.finishNext() != null) {}
    await settle();
    expect(await phoneRows(), 7);
    expect(job.failed, {108});
    expect(failed, [
      <int>{},
      {108},
    ]);
    await listening.cancel();
    expect(
      c.current,
      const AnalysisProgress(activity: AnalysisActivity.done, analysedCount: 8, songCount: 8),
    );
    await c.dispose();
  });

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
    expect(c.current.activity, AnalysisActivity.running, reason: '"Start now" ignores charging');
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
      const AnalysisProgress(activity: AnalysisActivity.notRunning, analysedCount: 1, songCount: 8),
    );
    await c.apply(AnalysisWish.aiOff);
    expect(
      c.current,
      const AnalysisProgress(activity: AnalysisActivity.done, analysedCount: 1, songCount: 8),
    );
    await c.dispose();
  });

  test('after a restart, results that waited are saved and the run goes on', () async {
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
    expect(job.pending, [103, 104, 105, 106, 107, 108], reason: 'nothing queued twice');
    expect(second.current.analysedCount, 2);
    await second.dispose();
  });

  test(
    'a song with NaN tags never blocks its batch: the rest are saved and it is analysed again',
    () async {
      // Results that waited while the app was closed, one from a broken decode.
      job.results[102] = nanResult();
      final first = controller();
      await first.start();
      await first.apply(AnalysisWish.now);
      job.finishNext();
      job.finishNext();
      await first.dispose();
      job.finishNext();

      final second = controller();
      await second.start();
      await second.apply(AnalysisWish.now);
      await settle();

      expect(await phoneRows(), 2, reason: '101 and 103 are saved');
      expect(await db.analysisQueries.analysisFor(songIds[1]), isNull, reason: 'no NaN row');
      expect(job.waitingResults, isEmpty, reason: 'the whole batch is taken');
      expect(job.pending, contains(102), reason: '102 is analysed again');
      expect(job.failed, isEmpty);
      await second.dispose();
    },
  );

  test('a batch that cannot be saved stays with the job and is saved next time', () async {
    final failing = _FailingWriter(db, FixedClock(DateTime(2026, 12, 5)).asClock, failures: 1);
    final c = AnalysisJobController(
      service: job,
      writer: failing,
      queries: db.analysisQueries,
      presentSongCount: db.songQueries.presentSongCount,
      saveBatchSongCount: batchSize,
      onResultsSaved: ({required isSoundDataChanged}) => savedBatches++,
    );
    await c.start();
    await c.apply(AnalysisWish.now);
    job.finishNext();
    await settle();
    expect(await phoneRows(), 0);
    expect(job.waitingResults.keys, [101], reason: 'not confirmed');
    expect(savedBatches, 0);

    job.finishNext();
    await settle();
    expect(await phoneRows(), 2, reason: 'the next status change saves them');
    expect(job.waitingResults, isEmpty);
    expect(savedBatches, 1);
    await c.dispose();
  });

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

  Future<void> takeAway(List<int> ids) => (db.update(
    db.songs,
  )..where((s) => s.id.isIn(ids))).write(const SongsCompanion(isMissing: Value(true)));

  test('songs of a folder that is unticked leave the queue, so the count goes on', () async {
    final c = controller();
    await c.start();
    await c.apply(AnalysisWish.now);

    await takeAway(songIds.sublist(0, 6));
    await c.songsChanged();

    expect(job.pending, [107, 108]);
    expect(c.current.songCount, 2);
    job.finishNext();
    await settle();
    expect(c.current.analysedCount, 1);
    await c.dispose();
  });

  test('a song in the library keeps its place when one that left had the same id', () async {
    final c = controller();
    await c.start();
    await c.apply(AnalysisWish.now);

    await takeAway([songIds.last]);
    await (db.update(db.songs)..where((s) => s.id.equals(songIds.last))).write(
      const SongsCompanion(mediaStoreId: Value(101)),
    );
    await c.songsChanged();

    expect(job.pending.first, 101);
    await c.dispose();
  });

  group('fill-in pass for songs tagged before languages', () {
    // Songs 101–103 were tagged on the phone before the language detector existed (version 0):
    // 101 and 102 are sung, 103 is instrumental. 104 has imported tags. 105–108 have no tags.
    Future<void> seedOldPhoneRows() async {
      for (final (i, sung) in [(0, true), (1, true), (2, false)]) {
        await seedAnalysis(
          db,
          songIds[i],
          embedding: axisEmbedding(i, Random(i)),
          hasVocals: sung,
          languageCode: null,
          languageProbability: null,
          source: AnalysisSource.phone,
        );
      }
      await seedAnalysis(db, songIds[3], embedding: axisEmbedding(3, Random(3)));
    }

    Future<SongAnalysisRow> row(int index) async =>
        (await db.analysisQueries.analysisFor(songIds[index]))!;

    test('queues only sung phone songs, marks instrumentals done, skips imported', () async {
      await seedOldPhoneRows();
      job.versions = const AnalysisPartVersions(language: 1, tempoKey: 0);
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      expect(job.pending, [105, 106, 107, 108, 101, 102]);
      expect(job.fillIns, {
        101: {FillInPart.language},
        102: {FillInPart.language},
      });
      expect((await row(2)).languageVersion, 1);
      expect((await row(2)).languageCode, isNull);
      expect((await row(3)).languageVersion, 0, reason: 'imported row');
      await c.dispose();
    });

    test('saves only the language, keeps the tags, and is not queued again', () async {
      await seedOldPhoneRows();
      job.versions = const AnalysisPartVersions(language: 1, tempoKey: 0);
      job.extras[101] = const SongExtras(languageCode: 'ja', languageProbability: 0.93);
      final before = await row(0);
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      while (job.finishNext() != null) {}
      await settle();
      final after = await row(0);
      expect(after.languageCode, 'ja');
      expect(after.languageProbability, 0.93);
      expect(after.languageVersion, 1);
      expect(after.style1, before.style1);
      expect(after.embedding, before.embedding);
      expect(after.tempoKeyVersion, 0);
      expect((await row(1)).languageVersion, 0, reason: 'no language found');
      expect((await row(1)).languageCode, isNull);

      await c.apply(AnalysisWish.now);
      expect(job.pending, isEmpty, reason: 'failed parts wait for an update');
      await c.dispose();
    });

    test('a failed language is tried once more after an app update', () async {
      await seedOldPhoneRows();
      job.versions = const AnalysisPartVersions(language: 1, tempoKey: 0);
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      while (job.finishNext() != null) {}
      await settle();
      await c.apply(AnalysisWish.now);
      expect(job.pending, isEmpty);

      job.appUpdated();
      job.extras[101] = const SongExtras(languageCode: 'ja', languageProbability: 0.93);
      await c.apply(AnalysisWish.now);
      // 105–108 were analysed in full meanwhile, sung but with no language found either.
      expect(job.fillIns.keys, [101, 102, 105, 106, 107, 108]);
      expect(job.fillIns[101], {FillInPart.language});
      while (job.finishNext() != null) {}
      await settle();
      expect((await row(0)).languageCode, 'ja');
      expect((await row(0)).languageVersion, 1);
      await c.dispose();
    });

    test('parts an older build saved empty (failed fill-ins) are asked for again', () async {
      // What builds before the fix saved for a fill-in that ran out of memory: every part
      // "done" with no value.
      await seedAnalysis(
        db,
        songIds[0],
        embedding: axisEmbedding(0, Random(0)),
        hasVocals: true,
        languageCode: null,
        languageProbability: null,
        source: AnalysisSource.phone,
      );
      await (db.update(db.songAnalysis)..where((a) => a.songId.equals(songIds[0]))).write(
        const SongAnalysisCompanion(
          languageVersion: Value(1),
          tempoKeyVersion: Value(1),
          loudnessVersion: Value(1),
        ),
      );
      job.versions = const AnalysisPartVersions(language: 1, tempoKey: 1, loudness: 1);
      job.extras[101] = const SongExtras(
        languageCode: 'ko',
        languageProbability: 0.8,
        bpm: 96,
        bpmConfidence: 2.5,
        musicalKey: 'A minor',
        keyStrength: 0.6,
        loudnessLufs: -10.5,
      );
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      expect(job.fillIns[101], {FillInPart.language, FillInPart.tempoKey, FillInPart.loudness});
      while (job.finishNext() != null) {}
      await settle();
      final filled = await row(0);
      expect(filled.languageCode, 'ko');
      expect(filled.bpm, 96);
      expect(filled.loudnessLufs, -10.5);
      await c.apply(AnalysisWish.now);
      expect(job.fillIns.containsKey(101), isFalse);
      await c.dispose();
    });

    test('a newer BPM/key detector fills in BPM and key, not the language', () async {
      await seedOldPhoneRows();
      job.versions = const AnalysisPartVersions(language: 0, tempoKey: 1);
      job.extras[103] = const SongExtras(
        bpm: 128,
        bpmConfidence: 3.1,
        musicalKey: 'Eb major',
        keyStrength: 0.7,
      );
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      expect(job.fillIns.keys, [101, 102, 103]);
      while (job.finishNext() != null) {}
      await settle();
      final filled = await row(2);
      expect(filled.bpm, 128);
      expect(filled.musicalKey, 'Eb major');
      expect(filled.tempoKeyVersion, 1);
      expect(filled.languageVersion, 0);
      await c.dispose();
    });

    test('songs with tags are never counted as left while fill-ins run', () async {
      await seedOldPhoneRows();
      for (var i = 4; i < 8; i++) {
        await seedAnalysis(
          db,
          songIds[i],
          embedding: axisEmbedding(i, Random(i)),
          source: AnalysisSource.phone,
          languageCode: null,
          languageProbability: null,
        );
      }
      job.versions = const AnalysisPartVersions(language: 1, tempoKey: 0);
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      expect(job.fillIns, isNotEmpty);
      expect(job.isRunning, isTrue);
      expect(
        c.current,
        const AnalysisProgress(activity: AnalysisActivity.done, analysedCount: 8, songCount: 8),
      );
      job.finishNext();
      await settle();
      expect(c.current.analysedCount, 8);
      await c.pause();
      await settle();
      expect(c.current.isPausedByUser, isTrue);
      expect(c.current.analysedCount, 8);
      await c.dispose();
    });

    test('a full analysis saves its language with the detector version', () async {
      job.versions = const AnalysisPartVersions(language: 1, tempoKey: 0);
      job.extras[105] = const SongExtras(languageCode: 'ko', languageProbability: 0.88);
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      while (job.finishNext() != null) {}
      await settle();
      final saved = await row(4);
      expect(saved.source, AnalysisSource.phone);
      expect(saved.languageCode, 'ko');
      expect(saved.languageVersion, 1);
      await c.apply(AnalysisWish.now);
      expect(job.pending, isEmpty, reason: 'nothing to fill in');
      await c.dispose();
    });
  });

  group('loudness fill-ins', () {
    // 101 has phone tags, 102 imported tags (the computer's tagger never measured loudness),
    // 103 phone tags already measured by meter 1. 104–108 have no tags.
    Future<void> seedRows() async {
      await seedAnalysis(
        db,
        songIds[0],
        embedding: axisEmbedding(0, Random(0)),
        source: AnalysisSource.phone,
      );
      await seedAnalysis(db, songIds[1], embedding: axisEmbedding(1, Random(1)));
      await seedAnalysis(
        db,
        songIds[2],
        embedding: axisEmbedding(2, Random(2)),
        source: AnalysisSource.phone,
      );
      await (db.update(db.songAnalysis)..where((a) => a.songId.equals(songIds[2]))).write(
        const SongAnalysisCompanion(loudnessVersion: Value(1), loudnessLufs: Value(-9.5)),
      );
    }

    Future<SongAnalysisRow> row(int index) async =>
        (await db.analysisQueries.analysisFor(songIds[index]))!;

    test('queues phone and imported songs not measured yet, and saves only the loudness', () async {
      await seedRows();
      job.versions = const AnalysisPartVersions(language: 0, tempoKey: 0, loudness: 1);
      job.extras[101] = const SongExtras(loudnessLufs: -8.25);
      job.extras[102] = const SongExtras(loudnessLufs: -11.5);
      job.extras[105] = const SongExtras(loudnessLufs: -12.0);
      final importedBefore = await row(1);
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      expect(job.fillIns, {
        101: {FillInPart.loudness},
        102: {FillInPart.loudness},
      });
      expect(
        c.current.activity,
        AnalysisActivity.running,
        reason: '104–108 still wait for their tags',
      );

      while (job.finishNext() != null) {}
      await settle();

      final phone = await row(0);
      expect(phone.loudnessLufs, -8.25);
      expect(phone.loudnessVersion, 1);
      final imported = await row(1);
      expect(imported.source, AnalysisSource.imported);
      expect(imported.loudnessLufs, -11.5);
      expect(imported.loudnessVersion, 1);
      expect(imported.style1, importedBefore.style1);
      expect(imported.languageCode, importedBefore.languageCode);
      expect(imported.embedding, importedBefore.embedding);
      expect((await row(2)).loudnessLufs, -9.5, reason: 'already measured');
      expect((await row(4)).loudnessVersion, 1, reason: 'full analysis');
      expect((await row(5)).loudnessVersion, 0, reason: 'silent, not saved');

      await c.apply(AnalysisWish.now);
      expect(
        job.pending,
        isEmpty,
        reason: 'nothing left to measure; silent songs wait for an update',
      );
      await c.dispose();
    });

    test('only loudness fill-ins left count as done, not as songs left', () async {
      await seedRows();
      for (var i = 3; i < 8; i++) {
        await seedAnalysis(db, songIds[i], embedding: axisEmbedding(i, Random(i)));
      }
      job.versions = const AnalysisPartVersions(language: 0, tempoKey: 0, loudness: 1);
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      expect(job.fillIns, hasLength(7));
      expect(
        c.current,
        const AnalysisProgress(activity: AnalysisActivity.done, analysedCount: 8, songCount: 8),
      );
      await c.dispose();
    });

    test('no loudness meter queues no loudness fill-ins', () async {
      await seedRows();
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      expect(job.fillIns, isEmpty);
      await c.dispose();
    });
  });

  group('Re-analyse library', () {
    test(
      'queues every song tagged on the phone again, not imported ones; Cancel stops it',
      () async {
        await seedAnalysis(db, songIds[0], embedding: axisEmbedding(0, Random(1)));
        final c = controller();
        await c.start();
        await c.apply(AnalysisWish.now);
        for (var i = 0; i < 7; i++) {
          job.finishNext();
        }
        await settle();
        expect(await phoneRows(), 7);
        expect(job.pending, isEmpty);

        await c.reanalyseAll();
        expect(job.pending, [102, 103, 104, 105, 106, 107, 108]);
        expect(c.current.activity, AnalysisActivity.running);
        expect(c.current.analysedCount, 1, reason: 'the songs waiting count as not analysed yet');

        await c.stopReanalysis(isPausedAgain: false);
        expect(job.pending, isEmpty);
        expect(await phoneRows(), 7, reason: 'songs not reached keep their tags');
        await c.dispose();
      },
    );

    test('goes on when the AI features are switched off and on again', () async {
      final first = controller();
      await first.start();
      await first.apply(AnalysisWish.now);
      for (var i = 0; i < 8; i++) {
        job.finishNext();
      }
      await settle();
      await first.reanalyseAll();
      job.finishNext();
      final left = [...job.pending];
      expect(left, isNotEmpty);

      await first.apply(AnalysisWish.aiOff);
      await settle();
      expect(job.finishNext(), isNull, reason: 'nothing runs while they are off');
      expect(first.current.activity, AnalysisActivity.done);
      expect(first.current.isPausedByUser, isFalse);
      await first.dispose();

      // Also when the app was closed in between.
      final second = controller();
      await second.start();
      await second.apply(AnalysisWish.aiOff);
      expect(job.finishNext(), isNull);
      await second.apply(AnalysisWish.now);
      await settle();
      expect(job.pending, left);
      expect(second.current.activity, AnalysisActivity.running);
      expect(job.finishNext(), left.first);
      await second.dispose();
    });

    test('a pause of the user stays when the app starts again', () async {
      final first = controller();
      await first.start();
      await first.apply(AnalysisWish.now);
      await first.pause();
      await first.dispose();

      final second = controller();
      await second.start();
      await second.apply(AnalysisWish.now);
      expect(job.isPaused, isTrue);
      await second.dispose();
    });

    test('does nothing while the user chose Not now', () async {
      final c = controller();
      await c.start();
      await c.apply(AnalysisWish.now);
      for (var i = 0; i < 8; i++) {
        job.finishNext();
      }
      await settle();
      await c.apply(AnalysisWish.notNow);
      await c.reanalyseAll();
      expect(job.pending, isEmpty);
      await c.dispose();
    });

    test('counts songs with tag fixes of their own once, leaving out library-wide fixes', () async {
      Future<void> labelFix(int? songId) => db
          .into(db.labelFixes)
          .insert(
            LabelFixesCompanion.insert(
              songId: Value(songId),
              field: LabelField.style,
              action: LabelFixAction.remove,
              value: const Value('Pop---K-pop'),
              createdAt: DateTime.utc(2026, 4, 1),
            ),
          );
      await labelFix(songIds[0]);
      await labelFix(songIds[0]);
      await labelFix(null);
      await db
          .into(db.tagFamilyFixes)
          .insert(
            TagFamilyFixesCompanion.insert(
              songId: Value(songIds[0]),
              family: TagFamily.instrument,
              action: LabelFixAction.set,
              value: const Value('violin'),
              createdAt: DateTime.utc(2026, 4, 3),
            ),
          );
      await db
          .into(db.tagFamilyFixes)
          .insert(
            TagFamilyFixesCompanion.insert(
              songId: Value(songIds[2]),
              family: TagFamily.mood,
              action: LabelFixAction.remove,
              value: const Value('party'),
              createdAt: DateTime.utc(2026, 4, 3),
            ),
          );
      expect(await db.analysisQueries.songsWithTagFixesCount(), 2);
    });
  });
}
