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

  /// Language, BPM, key and loudness each id gets (with the parts it was asked for); none by
  /// default.
  final Map<int, SongExtras> extras = {};

  /// What [partVersions] answers.
  AnalysisPartVersions versions = AnalysisPartVersions.none;

  final List<int> pending = [];

  /// Pending songs that only need language ([FillInPart.language]), BPM/key or loudness filled in.
  final Map<int, Set<FillInPart>> fillIns = {};
  final Set<int> failed = {};
  final Map<int, PhoneAnalysis> waitingResults = {};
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
    fillInCount: fillIns.length,
    waitingFillInCount: waitingResults.values
        .where((song) => song.result == null)
        .length,
  );

  bool get isRunning => currentStatus.activity == AnalysisJobActivity.running;

  void _emit() => _statuses.add(currentStatus);

  void setCharging(bool charging) {
    isCharging = charging;
    _emit();
  }

  /// Finishes the next song, like the worker does, if the job may run now. Returns its id. A
  /// fill-in never fails: it gets its asked-for parts' versions with the [extras] values.
  int? finishNext() {
    if (!isRunning) return null;
    final id = pending.removeAt(0);
    final parts = fillIns.remove(id);
    if (parts != null) {
      waitingResults[id] = PhoneAnalysis(
        mediaStoreId: id,
        result: null,
        extras: _extrasFor(
          id,
          language: parts.contains(FillInPart.language),
          tempoKey: parts.contains(FillInPart.tempoKey),
          loudness: parts.contains(FillInPart.loudness),
        ),
      );
      _emit();
      return id;
    }
    doneCount++;
    final result = results[id];
    if (result == null) {
      failed.add(id);
    } else {
      waitingResults[id] = PhoneAnalysis(
        mediaStoreId: id,
        result: result,
        extras: _extrasFor(id, language: true, tempoKey: true, loudness: true),
      );
    }
    _emit();
    return id;
  }

  /// Like the worker: each asked-for part gets the detector's version (0 when there is none) and
  /// the [extras] values.
  SongExtras _extrasFor(
    int id, {
    required bool language,
    required bool tempoKey,
    required bool loudness,
  }) {
    final made = extras[id] ?? SongExtras.none;
    final hasLanguage = language && versions.language > 0;
    final hasTempoKey = tempoKey && versions.tempoKey > 0;
    final hasLoudness = loudness && versions.loudness > 0;
    return SongExtras(
      languageVersion: hasLanguage ? versions.language : 0,
      languageCode: hasLanguage ? made.languageCode : null,
      languageProbability: hasLanguage ? made.languageProbability : null,
      tempoKeyVersion: hasTempoKey ? versions.tempoKey : 0,
      bpm: hasTempoKey ? made.bpm : null,
      bpmConfidence: hasTempoKey ? made.bpmConfidence : null,
      musicalKey: hasTempoKey ? made.musicalKey : null,
      keyStrength: hasTempoKey ? made.keyStrength : null,
      loudnessVersion: hasLoudness ? versions.loudness : 0,
      loudnessLufs: hasLoudness ? made.loudnessLufs : null,
    );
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
    if (pending.length == fillIns.length) {
      doneCount = 0;
      totalCount = 0;
    }
    pending.addAll(fresh);
    totalCount += fresh.length;
    this.onlyWhileCharging = onlyWhileCharging;
    _emit();
  }

  @override
  Future<void> startFillIn({
    required List<int> languageIds,
    required List<int> tempoKeyIds,
    required List<int> loudnessIds,
    required bool onlyWhileCharging,
  }) async {
    final known = {...pending, ...failed, ...waitingResults.keys};
    final added = <int, Set<FillInPart>>{};
    for (final id in languageIds) {
      if (!known.contains(id)) added[id] = {FillInPart.language};
    }
    for (final id in tempoKeyIds) {
      if (!known.contains(id)) {
        (added[id] ??= <FillInPart>{}).add(FillInPart.tempoKey);
      }
    }
    for (final id in loudnessIds) {
      if (!known.contains(id)) {
        (added[id] ??= <FillInPart>{}).add(FillInPart.loudness);
      }
    }
    pending.addAll(added.keys);
    fillIns.addAll(added);
    this.onlyWhileCharging = onlyWhileCharging;
    _emit();
  }

  @override
  Future<AnalysisPartVersions> partVersions() async => versions;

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
    fillIns.clear();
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
      ...waitingResults.values.where((song) => song.result != null),
      ...waitingResults.values.where((song) => song.result == null),
    ].take(maxCount).toList();
  }

  @override
  Future<void> confirmResults(List<int> mediaStoreIds) async {
    mediaStoreIds.forEach(waitingResults.remove);
    _emit();
  }
}

/// What a fake fill-in asks for.
enum FillInPart { language, tempoKey, loudness }
