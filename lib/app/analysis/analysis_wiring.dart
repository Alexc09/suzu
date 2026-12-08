import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../data/analysis/analysis_running.dart';
import '../../data/analysis/phone_analysis_writer.dart';
import '../../data/providers.dart';
import '../../features/settings/app_settings.dart';
import '../../features/settings/app_settings_view_model.dart';
import '../../platform/providers.dart';
import 'analysis_job_controller.dart';

/// What the user asked for, from the saved settings. Nothing runs before onboarding is done.
AnalysisWish analysisWishOf(AppSettings settings) {
  if (!settings.isAiEnabled) return AnalysisWish.aiOff;
  if (!settings.isOnboardingFinished) return AnalysisWish.notNow;
  return switch (settings.analysisStart) {
    AnalysisStart.now => AnalysisWish.now,
    AnalysisStart.onlyWhileCharging => AnalysisWish.onlyWhileCharging,
    AnalysisStart.notNow => AnalysisWish.notNow,
  };
}

final analysisJobControllerProvider = Provider<AnalysisJobController>((ref) {
  final db = ref.watch(databaseProvider);
  final controller = AnalysisJobController(
    service: ref.watch(analysisJobServiceProvider),
    writer: PhoneAnalysisWriter(db, ref.watch(clockProvider)),
    queries: db.analysisQueries,
    presentSongCount: db.songQueries.presentSongCount,
    saveBatchSongCount: ref.watch(tuningProvider).analysis.saveBatchSongCount,
    onResultsSaved: () {
      ref.read(soundRepositoryProvider).invalidate();
      ref.read(analysisResultsRevisionProvider.notifier).bump();
    },
  );
  ref.onDispose(controller.dispose);
  return controller;
});

/// Starts the job once per app start, then follows the settings and library changes. Read by
/// the main shell.
final analysisJobRunnerProvider = Provider<void>((ref) {
  final controller = ref.watch(analysisJobControllerProvider);
  unawaited(controller.start());
  ref.listen(
    appSettingsProvider.select(analysisWishOf),
    (_, wish) => unawaited(controller.apply(wish)),
    fireImmediately: true,
  );
  final db = ref.watch(databaseProvider);
  final songsChanged = db
      .tableUpdates(TableUpdateQuery.onTable(db.songs))
      .listen((_) => unawaited(controller.songsChanged()));
  ref.onDispose(songsChanged.cancel);
});

/// Screens' analysis buttons: "Start now" and its Undo change the saved choice (the controller
/// follows it); pause and resume go to the job.
class _AppAnalysisControls implements AnalysisControls {
  _AppAnalysisControls(this._ref);

  final Ref _ref;

  @override
  Future<void> startWithoutCharging() => _ref
      .read(appSettingsProvider.notifier)
      .setAnalysisStart(AnalysisStart.now);

  @override
  Future<void> waitForCharging() => _ref
      .read(appSettingsProvider.notifier)
      .setAnalysisStart(AnalysisStart.onlyWhileCharging);

  @override
  Future<void> pause() => _ref.read(analysisJobControllerProvider).pause();

  @override
  Future<void> resume() => _ref.read(analysisJobControllerProvider).resume();

  @override
  Future<void> reanalyseAll() =>
      _ref.read(analysisJobControllerProvider).reanalyseAll();

  @override
  Future<void> stopReanalysis() =>
      _ref.read(analysisJobControllerProvider).stopReanalysis();

  @override
  Future<void> resultsRestored(List<int> mediaStoreIds) =>
      _ref.read(analysisJobControllerProvider).resultsRestored(mediaStoreIds);
}

List<Override> analysisOverrides() => [
  analysisProgressSourceProvider.overrideWith(
    (ref) => ref.watch(analysisJobControllerProvider),
  ),
  analysisControlsProvider.overrideWith(_AppAnalysisControls.new),
];
