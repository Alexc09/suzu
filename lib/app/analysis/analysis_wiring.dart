import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../data/analysis/analysis_running.dart';
import '../../data/analysis/phone_analysis_writer.dart';
import '../../data/library_chords/library_chords_controller.dart';
import '../../data/providers.dart';
import '../../features/now_playing/chords/chord_analysis_controller.dart';
import '../../features/settings/app_settings.dart';
import '../../features/settings/app_settings_view_model.dart';
import '../../platform/providers.dart';
import '../wiring/song_loudness_sync.dart';
import '../wiring/start_up_scan.dart';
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
    cutOffSongIds: () => cutOffSongIds(ref),
    startScanEnded: () => ref.read(startUpScanProvider).ended,
    saveBatchSongCount: ref.watch(tuningProvider).analysis.saveBatchSongCount,
    onResultsSaved: ({required isSoundDataChanged}) {
      if (isSoundDataChanged) ref.read(soundRepositoryProvider).invalidate();
      ref.read(analysisResultsRevisionProvider.notifier).bump();
    },
  );
  ref.onDispose(controller.dispose);
  return controller;
});

/// The songs whose save was cut off and that are not put back yet.
Future<Set<int>> cutOffSongIds(Ref ref) async {
  try {
    final broken = await ref.read(songRescueServiceProvider).findBroken();
    return {for (final song in broken) song.mediaStoreId};
  } on Object catch (error) {
    // Then their results count like any other song's; the app start asks again.
    debugPrint('Analysis: could not look for cut-off songs: $error');
    return const {};
  }
}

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
  Future<void> startWithoutCharging() =>
      _ref.read(appSettingsProvider.notifier).setAnalysisStart(AnalysisStart.now);

  @override
  Future<void> waitForCharging() =>
      _ref.read(appSettingsProvider.notifier).setAnalysisStart(AnalysisStart.onlyWhileCharging);

  @override
  Future<void> pause() => _ref.read(analysisJobControllerProvider).pause();

  @override
  Future<void> resume() => _ref.read(analysisJobControllerProvider).resume();

  @override
  Future<int> reanalysableSongCount() =>
      _ref.read(analysisJobControllerProvider).reanalysableSongCount();

  @override
  Future<bool> reanalyseAll() => _ref.read(analysisJobControllerProvider).reanalyseAll();

  @override
  Future<void> stopReanalysis({required bool isPausedAgain}) =>
      _ref.read(analysisJobControllerProvider).stopReanalysis(isPausedAgain: isPausedAgain);

  @override
  Future<void> resultsRestored(List<int> mediaStoreIds) =>
      _ref.read(analysisJobControllerProvider).resultsRestored(mediaStoreIds);

  @override
  Future<void> songFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame}) async {
    try {
      await _ref
          .read(libraryChordsProvider.notifier)
          .songFilesChanged(mediaStoreIds, isSoundSame: isSoundSame);
      if (!isSoundSame) {
        _ref.read(chordAnalysisProvider.notifier).songsStartedAgain(mediaStoreIds);
      }
    } on Object catch (error) {
      // As below.
      debugPrint('Chords of all songs: could not tell the run about changed songs: $error');
    }
    try {
      await _ref
          .read(analysisJobControllerProvider)
          .songFilesChanged(mediaStoreIds, isSoundSame: isSoundSame);
      // The job gave the player the loudness of the old file before the app saved it.
      if (!isSoundSame) await _ref.read(songLoudnessSyncProvider).sendAgain(mediaStoreIds);
    } on Object catch (error) {
      // The files are changed all the same, and the library must follow them.
      debugPrint('Analysis: could not tell the job about changed songs: $error');
    }
  }

  @override
  Future<void> queueSongs() => _ref.read(analysisJobControllerProvider).songsChanged();
}

List<Override> analysisOverrides() => [
  analysisProgressSourceProvider.overrideWith((ref) => ref.watch(analysisJobControllerProvider)),
  analysisControlsProvider.overrideWith(_AppAnalysisControls.new),
];
