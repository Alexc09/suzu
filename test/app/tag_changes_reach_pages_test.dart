import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/analysis/analysis_job_controller.dart' show AnalysisWish;
import 'package:music_player/app/analysis/analysis_wiring.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/long_mix.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/home/home_host.dart';
import 'package:music_player/features/home/home_view_model.dart';
import 'package:music_player/features/mixes/mixes_view_model.dart';
import 'package:music_player/features/stats/stats_library.dart';
import 'package:music_player/features/tag_fixes/tag_fix.dart';
import 'package:music_player/features/tag_fixes/tag_fix_actions.dart';
import 'package:music_player/platform/fake_analysis_job_service.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../data/test_kit.dart';
import '../features/home/home_test_kit.dart';

class _Clock implements core.Clock {
  @override
  DateTime now() => _now;
}

final _now = DateTime(2026, 6, 20, 15);

/// Tag fixes and restored tags reach the pages that are open below, or kept, while they are made.
void main() {
  const songCount = 24;
  late AppDatabase db;
  late FakeAnalysisJobService job;
  late ProviderContainer container;
  late List<int> ids;

  setUp(() async {
    db = inMemoryDatabase();
    job = FakeAnalysisJobService();
    ids = await seedSongs(db, [
      for (var i = 1; i <= songCount; i++)
        scannedSong(i, fileName: 's$i.mp3', artist: 'A$i', durationMs: i == 1 ? 3000000 : 200000),
    ]);
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(_now).asClock),
        core.clockProvider.overrideWithValue(_Clock()),
        tuningProvider.overrideWithValue(const Tuning(mixes: MixTuning(mixCount: 3))),
        aiEnabledProvider.overrideWithValue(true),
        homeHostProvider.overrideWithValue(FakeHomeHost()),
        libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore({})),
        analysisJobServiceProvider.overrideWithValue(job),
        ...analysisOverrides(),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> analyseAll() async {
    final random = Random(3);
    for (var i = 0; i < ids.length; i++) {
      await seedAnalysis(
        db,
        ids[i],
        embedding: axisEmbedding(i % 3, random, noise: 0.2),
        moodHappy: 0.9,
      );
    }
  }

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 400));

  test('Your stats, open below the player, counts a mood fix and its Undo', () async {
    await analyseAll();
    final stats = container.listen(statsLibraryProvider, (_, _) {});
    int? happyCount() =>
        stats.read().value!.moods.where((mood) => mood.label == 'happy').firstOrNull?.songCount;
    await settle();
    expect(happyCount(), songCount);

    final labels = container.read(labelsRepositoryProvider);
    final fixId = await labels.addTagFamilyFix(
      TagFamilyFix(
        songId: ids[3],
        family: TagFamily.mood,
        action: LabelFixAction.remove,
        value: 'happy',
      ),
    );
    await settle();
    expect(happyCount(), songCount - 1);

    await labels.removeTagFamilyFix(fixId);
    await settle();
    expect(happyCount(), songCount);
  });

  test('Your stats are complete once the songs without tags are those that failed', () async {
    await analyseAll();
    await (db.delete(db.songAnalysis)..where((row) => row.songId.equals(ids.first))).go();
    final stats = container.listen(statsLibraryProvider, (_, _) {});
    final controller = container.read(analysisJobControllerProvider);
    unawaited(controller.start());
    await controller.apply(AnalysisWish.onlyWhileCharging);
    await settle();
    expect(stats.read().value!.isSoFar, isTrue);

    await container.read(analysisControlsProvider).queueSongs();
    job.setCharging(true);
    while (job.finishNext() != null) {}
    await settle();
    expect(job.failed, {1});
    expect(stats.read().value!.analysedCount, songCount - 1);
    expect(stats.read().value!.isSoFar, isFalse);
  });

  test('Home and the mixes follow "This is a mix"', () async {
    await analyseAll();
    await seedPlay(db, ids[1], _now.subtract(const Duration(hours: 3)));
    await seedPlay(db, ids[0], _now.subtract(const Duration(hours: 1)));
    final home = container.listen(homeViewModelProvider, (_, _) {});
    final mixes = container.listen(mixesViewModelProvider, (_, _) {});
    await settle();
    expect(home.read().value!.moreLikeRow!.seed.id, ids[0]);
    final mixesBefore = mixes.read().value;

    await container
        .read(labelsRepositoryProvider)
        .addFix(
          UserLabelFix(
            songId: ids[0],
            field: LabelField.longFile,
            action: LabelFixAction.set,
            value: LongFileValue.mix,
          ),
        );
    await settle();
    expect(home.read().value!.moreLikeRow!.seed.id, ids[1]);
    expect(mixes.read().value, isNot(same(mixesBefore)));
  });

  test('a fix of many songs, and its Undo, load the pages again once', () async {
    await analyseAll();
    var ticks = 0;
    container.listen(analysisResultsRevisionProvider, (_, _) => ticks++);
    final undo = await container
        .read(tagFixActionsProvider)
        .applyToAll(ids.sublist(2, 12), const TempoChoice(90));
    await settle();
    expect(ticks, 1);
    expect(await db.labelQueries.allFixes(), hasLength(10));
    await undo();
    await settle();
    expect(ticks, 2);
    expect(await db.labelQueries.allFixes(), isEmpty);
  });

  test('a change that is not about tags does not load the tag pages again', () async {
    await analyseAll();
    var loads = 0;
    container.listen(statsLibraryProvider, (_, next) => loads += next.isLoading ? 0 : 1);
    await settle();
    loads = 0;
    await container.read(favouritesRepositoryProvider).addFavourite(ids[2]);
    await seedPlay(db, ids[2], _now);
    await settle();
    expect(loads, 0);
  });

  test('restored tags reach Home, Your stats and the analysis job', () async {
    await seedPlay(db, ids[1], _now.subtract(const Duration(hours: 3)));
    final home = container.listen(homeViewModelProvider, (_, _) {});
    final stats = container.listen(statsLibraryProvider, (_, _) {});
    final controller = container.read(analysisJobControllerProvider);
    // It ends only after the app's start scan, which does not run here.
    unawaited(controller.start());
    await controller.apply(AnalysisWish.onlyWhileCharging);
    await settle();
    expect(home.read().value!.analysedSongCount, 0);
    expect(controller.current.activity, AnalysisActivity.waitingForCharging);

    await analyseAll();
    await container.read(analysisControlsProvider).resultsRestored([
      for (var i = 1; i <= songCount; i++) i,
    ]);
    await settle();

    expect(home.read().value!.analysedSongCount, songCount);
    expect(home.read().value!.moreLikeRow, isNotNull);
    expect(home.read().value!.mixCount, greaterThan(0));
    expect(stats.read().value!.analysedCount, songCount);
    expect(job.pending.toSet().difference(job.fillIns.keys.toSet()), isEmpty);
    expect(controller.current.activity, AnalysisActivity.done);
    expect(controller.current.analysedCount, songCount);
  });
}
