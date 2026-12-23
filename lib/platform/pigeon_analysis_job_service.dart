import 'dart:async';

import 'analysis_job_service.dart';
import 'bridge/bridge.g.dart' as pg;
import 'models.dart';
import 'pigeon_analysis_service.dart';

/// [AnalysisJobService] backed by the Kotlin AnalysisBridge and its job.
class PigeonAnalysisJobService implements AnalysisJobService {
  PigeonAnalysisJobService({pg.AnalysisHostApi? hostApi})
    : _hostApi = hostApi ?? pg.AnalysisHostApi() {
    pg.AnalysisEvents.setUp(_AnalysisEventsReceiver(_statuses.add));
  }

  final pg.AnalysisHostApi _hostApi;
  final _statuses = StreamController<AnalysisJobStatus>.broadcast();

  @override
  Future<void> start(
    List<int> mediaStoreIds, {
    required bool onlyWhileCharging,
  }) => _hostApi.startJob(mediaStoreIds, onlyWhileCharging);

  @override
  Future<void> startAgain(List<int> mediaStoreIds, {required bool onlyWhileCharging}) =>
      _hostApi.startJobAgain(mediaStoreIds, onlyWhileCharging);

  @override
  Future<void> startFillIn({
    required List<int> lengthIds,
    required List<int> languageIds,
    required List<int> tempoKeyIds,
    required List<int> loudnessIds,
    required bool onlyWhileCharging,
  }) => _hostApi.startFillIn(
    lengthIds,
    languageIds,
    tempoKeyIds,
    loudnessIds,
    onlyWhileCharging,
  );

  @override
  Future<AnalysisPartVersions> partVersions() async {
    final versions = await _hostApi.partVersions();
    return AnalysisPartVersions(
      language: versions.language,
      tempoKey: versions.tempoKey,
      loudness: versions.loudness,
    );
  }

  @override
  Future<void> setOnlyWhileCharging(bool onlyWhileCharging) =>
      _hostApi.setOnlyWhileCharging(onlyWhileCharging);

  @override
  Future<void> setLibrarySongCount(int songCount) =>
      _hostApi.setLibrarySongCount(songCount);

  @override
  Future<void> pause() => _hostApi.pauseJob();

  @override
  Future<void> resume() => _hostApi.resumeJob();

  @override
  Future<void> cancel() => _hostApi.cancelJob();

  @override
  Future<void> remove(List<int> mediaStoreIds) => _hostApi.removeFromJob(mediaStoreIds);

  @override
  Future<void> songFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame}) =>
      _hostApi.songFilesChanged(mediaStoreIds, isSoundSame);

  @override
  Future<AnalysisJobStatus> status() async =>
      jobStatusFromBridge(await _hostApi.getJobStatus());

  @override
  Stream<AnalysisJobStatus> get statuses => _statuses.stream;

  @override
  Future<List<PhoneAnalysis>> takeResults(int maxCount) async => [
    for (final taken in await _hostApi.takeResults(maxCount))
      PhoneAnalysis(
        mediaStoreId: taken.mediaStoreId,
        result: switch (taken.result) {
          final result? => songAnalysisFromBridge(result),
          null => null,
        },
        extras: extrasFromBridge(taken.extras),
      ),
  ];

  @override
  Future<void> confirmResults(List<int> mediaStoreIds) =>
      _hostApi.confirmResults(mediaStoreIds);

  void dispose() {
    pg.AnalysisEvents.setUp(null);
    _statuses.close();
  }
}

AnalysisJobStatus jobStatusFromBridge(pg.AnalysisJobStatus status) =>
    AnalysisJobStatus(
      activity: switch (status.activity) {
        pg.AnalysisJobActivity.idle => AnalysisJobActivity.idle,
        pg.AnalysisJobActivity.running => AnalysisJobActivity.running,
        pg.AnalysisJobActivity.waitingForCharging =>
          AnalysisJobActivity.waitingForCharging,
        pg.AnalysisJobActivity.paused => AnalysisJobActivity.paused,
      },
      doneCount: status.doneCount,
      totalCount: status.totalCount,
      waitingResultCount: status.waitingResultCount,
      failedIds: status.failedIds.toSet(),
      fillInCount: status.fillInCount,
      waitingFillInCount: status.waitingFillInCount,
      minutesLeft: status.minutesLeft,
    );

SongExtras extrasFromBridge(pg.SongExtras extras) => SongExtras(
  languageVersion: extras.languageVersion,
  languageCode: extras.language,
  languageProbability: extras.languageProbability,
  tempoKeyVersion: extras.tempoKeyVersion,
  bpm: extras.bpm,
  bpmConfidence: extras.bpmConfidence,
  musicalKey: extras.musicalKey,
  keyStrength: extras.keyStrength,
  loudnessVersion: extras.loudnessVersion,
  loudnessLufs: extras.loudnessLufs,
);

class _AnalysisEventsReceiver implements pg.AnalysisEvents {
  _AnalysisEventsReceiver(this._onStatus);

  final void Function(AnalysisJobStatus) _onStatus;

  @override
  void onJobStatusChanged(pg.AnalysisJobStatus status) =>
      _onStatus(jobStatusFromBridge(status));
}
