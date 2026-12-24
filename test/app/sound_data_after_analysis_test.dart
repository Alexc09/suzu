import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/analysis/analysis_wiring.dart';
import 'package:music_player/app/wiring/start_up_scan.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/embedding_codec.dart';
import 'package:music_player/data/logic/similarity.dart';
import 'package:music_player/data/logic/sound_mixes.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/platform/fake_analysis_job_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../data/test_kit.dart';
import 'analysis_job_controller_test.dart' show phoneResult;

/// The results are saved only after the scan at the app's start.
class _EndedStartUpScan extends StartUpScan {
  _EndedStartUpScan(super.ref);

  @override
  Future<void> get ended => Future.value();
}

/// Which saved results make the app load the sound data and build the sound mixes again. The app's
/// own wiring of the analysis job runs; a kept result is the same object as before.
void main() {
  late AppDatabase db;
  late FakeAnalysisJobService job;
  late ProviderContainer container;
  late List<int> ids;
  late EmbeddingMatrix matrixBefore;
  late List<SoundMix> mixesBefore;

  Future<void> settle() => pumpEventQueue(times: 200);

  /// Ten songs that the phone analysed before, and the app opened with [versions] of the detectors.
  Future<void> openApp({
    AnalysisPartVersions versions = AnalysisPartVersions.none,
    int withoutLength = 0,
  }) async {
    db = inMemoryDatabase();
    addTearDown(db.close);
    job = FakeAnalysisJobService(isCharging: true)..versions = versions;
    ids = await seedSongs(db, [
      for (var i = 1; i <= 10; i++) scannedSong(i, durationMs: i <= withoutLength ? 0 : 200000),
    ]);
    final random = Random(3);
    for (final (index, id) in ids.indexed) {
      await seedAnalysis(
        db,
        id,
        embedding: axisEmbedding(index % 3, random, dimensions: embeddingSize),
        source: AnalysisSource.phone,
      );
    }
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        playerServiceProvider.overrideWithValue(FakePlayerService()),
        soundServiceProvider.overrideWithValue(FakeSoundService()),
        songRescueServiceProvider.overrideWithValue(FakeSongRescueService()),
        startUpScanProvider.overrideWith(_EndedStartUpScan.new),
        analysisJobServiceProvider.overrideWithValue(job),
        initialAppSettingsProvider.overrideWithValue(
          const AppSettings(isOnboardingFinished: true, analysisStart: AnalysisStart.now),
        ),
        ...analysisOverrides(),
      ],
    );
    addTearDown(container.dispose);
    final sound = container.read(soundRepositoryProvider);
    matrixBefore = await sound.embeddingMatrix();
    mixesBefore = await sound.soundMixes();
    expect(mixesBefore, isNotEmpty);
    container.read(analysisJobRunnerProvider);
    await settle();
  }

  Future<({bool matrix, bool mixes})> isKept() async {
    final sound = container.read(soundRepositoryProvider);
    return (
      matrix: identical(await sound.embeddingMatrix(), matrixBefore),
      mixes: identical(await sound.soundMixes(), mixesBefore),
    );
  }

  Future<void> finishJob() async {
    while (job.finishNext() != null) {}
    await settle();
  }

  const extras = SongExtras(
    languageVersion: 1,
    languageCode: 'ja',
    languageProbability: 0.9,
    tempoKeyVersion: 1,
    bpm: 120,
    bpmConfidence: 3,
    musicalKey: 'C major',
    keyStrength: 0.8,
    loudnessVersion: 1,
    loudnessLufs: -9,
  );

  for (final (name, versions) in [
    ('loudness', const AnalysisPartVersions(language: 0, tempoKey: 0, loudness: 1)),
    ('tempo and key', const AnalysisPartVersions(language: 0, tempoKey: 1, loudness: 0)),
    ('language', const AnalysisPartVersions(language: 1, tempoKey: 0, loudness: 0)),
  ]) {
    test('a filled-in $name reaches the screens and builds no mixes again', () async {
      await openApp(versions: versions);
      var ticks = 0;
      container.listen(analysisResultsRevisionProvider, (_, _) => ticks++);
      expect(job.pending, hasLength(10), reason: 'the fill-ins wait');
      for (var id = 1; id <= 10; id++) {
        job.extras[id] = extras;
      }
      await finishJob();

      expect(ticks, greaterThan(0));
      final row = (await db.analysisQueries.analysisFor(ids.first))!;
      expect(
        [row.loudnessVersion, row.tempoKeyVersion, row.languageVersion],
        [versions.loudness, versions.tempoKey, versions.language],
        reason: 'saved',
      );
      expect(await isKept(), (matrix: true, mixes: true));
    });
  }

  test('a song analysed again gives new sound data and mixes', () async {
    await openApp();
    for (var id = 1; id <= 10; id++) {
      job.results[id] = phoneResult('Rock---Indie Rock');
    }
    await container.read(analysisControlsProvider).reanalyseAll();
    await finishJob();

    expect(await isKept(), (matrix: false, mixes: false));
    final matrix = await container.read(soundRepositoryProvider).embeddingMatrix();
    expect(matrix.row(0), everyElement(0), reason: 'the new embedding');
  });

  test('a length found by the analysis gives new mixes', () async {
    await openApp(withoutLength: 1);
    job.results[1] = phoneResult('Rock---Indie Rock');
    await finishJob();
    expect((await isKept()).mixes, isFalse);
  });

  test('a restored backup gives new sound data and mixes', () async {
    await openApp();
    await container.read(analysisControlsProvider).resultsRestored([1]);
    await settle();
    expect(await isKept(), (matrix: false, mixes: false));
  });
}
