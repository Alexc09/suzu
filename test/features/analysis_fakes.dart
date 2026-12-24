import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:music_player/data/analysis/analysis_running.dart';

/// A stand-in for lib/app's analysis job: screens read [progress] and the test reads [calls].
/// Like the real job, it sends the current value first, then every change.
class FakeAnalysis implements AnalysisProgressSource, AnalysisControls {
  FakeAnalysis([this._progress = AnalysisProgress.done]);

  AnalysisProgress _progress;
  final _changes = StreamController<AnalysisProgress>.broadcast();

  /// The control calls in order: 'startWithoutCharging', 'waitForCharging', 'pause', 'resume',
  /// 'reanalyseAll', 'stopReanalysis'.
  final List<String> calls = [];

  /// What [reanalysableSongCount] answers.
  int reanalysableSongs = 1;

  AnalysisProgress get progress => _progress;

  set progress(AnalysisProgress next) {
    _progress = next;
    _changes.add(next);
  }

  /// Overrides for a ProviderScope.
  List<Override> get overrides => [
    analysisProgressSourceProvider.overrideWithValue(this),
    analysisControlsProvider.overrideWithValue(this),
  ];

  @override
  Stream<AnalysisProgress> watchProgress() async* {
    yield _progress;
    yield* _changes.stream;
  }

  /// MediaStore ids that [watchFailedSongs] gives.
  Set<int> failedSongs = const {};

  @override
  Stream<Set<int>> watchFailedSongs() => Stream.value(failedSongs);

  @override
  Future<void> startWithoutCharging() async => calls.add('startWithoutCharging');

  @override
  Future<void> waitForCharging() async => calls.add('waitForCharging');

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<int> reanalysableSongCount() async => reanalysableSongs;

  @override
  Future<bool> reanalyseAll() async {
    calls.add('reanalyseAll');
    return false;
  }

  @override
  Future<void> stopReanalysis({required bool isPausedAgain}) async => calls.add('stopReanalysis');

  /// The songs of each [resultsRestored] call.
  final List<List<int>> restored = [];

  @override
  Future<void> resultsRestored(List<int> mediaStoreIds) async => restored.add(mediaStoreIds);

  @override
  Future<void> songFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame}) async =>
      calls.add('songFilesChanged $mediaStoreIds${isSoundSame ? '' : ', another sound'}');

  @override
  Future<void> queueSongs() async => calls.add('queueSongs');
}

AnalysisProgress runningProgress(int done, int total, {int? minutesLeft}) => AnalysisProgress(
  activity: AnalysisActivity.running,
  analysedCount: done,
  songCount: total,
  minutesLeft: minutesLeft,
);

AnalysisProgress waitingProgress(int done, int total) => AnalysisProgress(
  activity: AnalysisActivity.waitingForCharging,
  analysedCount: done,
  songCount: total,
);

AnalysisProgress notRunningProgress(int done, int total, {bool isPausedByUser = false}) =>
    AnalysisProgress(
      activity: AnalysisActivity.notRunning,
      analysedCount: done,
      songCount: total,
      isPausedByUser: isPausedByUser,
    );

AnalysisProgress doneProgress(int total) =>
    AnalysisProgress(activity: AnalysisActivity.done, analysedCount: total, songCount: total);
