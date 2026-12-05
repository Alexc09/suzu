import 'dart:async';

import 'analysis_job_service.dart';
import 'models.dart';

/// In-memory [AnalysisJobService] that follows the Kotlin job's rules (AnalysisJobPlan): songs
/// queue in order, known ones are skipped, a run starts when songs are added to an empty queue,
/// pausing stops it, and only-while-charging waits for [isCharging]. The test moves it on with
/// [finishNext].
class FakeAnalysisJobService implements AnalysisJobService {
  FakeAnalysisJobService({this.isCharging = false});

  /// What each MediaStore id analyses to; ids without one fail.
  final Map<int, SongAnalysisResult> results = {};

  final List<int> pending = [];
  final Set<int> failed = {};
  final Map<int, SongAnalysisResult> waitingResults = {};
  int doneCount = 0;
  int totalCount = 0;
  bool onlyWhileCharging = true;
  bool isPaused = false;
  bool isCharging;

  /// Every `takeResults` call's maxCount, in order.
  final List<int> takeCalls = [];

  final _statuses = StreamController<AnalysisJobStatus>.broadcast();

  AnalysisJobStatus get currentStatus => AnalysisJobStatus(
    activity: switch (pending) {
      [] => AnalysisJobActivity.idle,
      _ when isPaused => AnalysisJobActivity.paused,
      _ when onlyWhileCharging && !isCharging =>
        AnalysisJobActivity.waitingForCharging,
      _ => AnalysisJobActivity.running,
    },
    doneCount: doneCount,
    totalCount: totalCount,
    waitingResultCount: waitingResults.length,
    failedCount: failed.length,
  );

  bool get isRunning => currentStatus.activity == AnalysisJobActivity.running;

  void _emit() => _statuses.add(currentStatus);

  void setCharging(bool charging) {
    isCharging = charging;
    _emit();
  }

  /// Finishes the next song, like the worker does, if the job may run now. Returns its id.
  int? finishNext() {
    if (!isRunning) return null;
    final id = pending.removeAt(0);
    doneCount++;
    final result = results[id];
    if (result == null) {
      failed.add(id);
    } else {
      waitingResults[id] = result;
    }
    _emit();
    return id;
  }

  @override
  Future<void> start(
    List<int> mediaStoreIds, {
    required bool onlyWhileCharging,
  }) async {
    final known = {...pending, ...failed, ...waitingResults.keys};
    final fresh = [
      for (final id in mediaStoreIds.toSet())
        if (!known.contains(id)) id,
    ];
    if (pending.isEmpty) {
      doneCount = 0;
      totalCount = 0;
    }
    pending.addAll(fresh);
    totalCount += fresh.length;
    this.onlyWhileCharging = onlyWhileCharging;
    _emit();
  }

  @override
  Future<void> setOnlyWhileCharging(bool onlyWhileCharging) async {
    this.onlyWhileCharging = onlyWhileCharging;
    _emit();
  }

  @override
  Future<void> pause() async {
    isPaused = true;
    _emit();
  }

  @override
  Future<void> resume() async {
    isPaused = false;
    _emit();
  }

  @override
  Future<void> cancel() async {
    pending.clear();
    doneCount = 0;
    totalCount = 0;
    isPaused = false;
    _emit();
  }

  @override
  Future<AnalysisJobStatus> status() async => currentStatus;

  @override
  Stream<AnalysisJobStatus> get statuses => _statuses.stream;

  @override
  Future<List<PhoneAnalysis>> takeResults(int maxCount) async {
    takeCalls.add(maxCount);
    return [
      for (final MapEntry(:key, :value) in waitingResults.entries.take(
        maxCount,
      ))
        PhoneAnalysis(mediaStoreId: key, result: value),
    ];
  }

  @override
  Future<void> confirmResults(List<int> mediaStoreIds) async {
    mediaStoreIds.forEach(waitingResults.remove);
    _emit();
  }
}
