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
  /// With [FillInPart.length] the whole song is analysed again.
  final Map<int, Set<FillInPart>> fillIns = {};
  final Set<int> _waitingFillIns = {};
  final Set<int> failed = {};

  /// Parts that came out empty (no [extras] value) in this app build: saved with version 0 and not
  /// queued again until [appUpdated], as the Kotlin job does.
  final Map<int, Set<FillInPart>> failedParts = {};
  final Map<int, PhoneAnalysis> waitingResults = {};
  int doneCount = 0;
  int totalCount = 0;
  bool onlyWhileCharging = true;
  bool isPaused = false;

  /// The last library song count the app sent (null: never sent).
  int? librarySongCount;
  bool isCharging;

  /// The time left the phone's speed gives (null: not known yet). Like the Kotlin job, it is sent
  /// only while full analyses run.
  int? minutesLeft;

  /// Every `takeResults` call's maxCount, in order.
  final List<int> takeCalls = [];

  final _statuses = StreamController<AnalysisJobStatus>.broadcast();

  AnalysisJobActivity get _activity => switch (pending) {
    [] => AnalysisJobActivity.idle,
    _ when isPaused => AnalysisJobActivity.paused,
    _ when onlyWhileCharging && !isCharging =>
      AnalysisJobActivity.waitingForCharging,
    _ => AnalysisJobActivity.running,
  };

  AnalysisJobStatus get currentStatus => AnalysisJobStatus(
    activity: _activity,
    doneCount: doneCount,
    totalCount: totalCount,
    waitingResultCount: waitingResults.length,
    failedIds: {...failed},
    fillInCount: fillIns.length,
    waitingFillInCount: waitingResults.keys.where(_waitingFillIns.contains).length,
    minutesLeft:
        _activity == AnalysisJobActivity.running &&
            pending.length > fillIns.length
        ? minutesLeft
        : null,
  );

  bool get isRunning => currentStatus.activity == AnalysisJobActivity.running;

  void _emit() => _statuses.add(currentStatus);

  void setCharging(bool charging) {
    isCharging = charging;
    _emit();
  }

  /// A new app build: failed songs and parts are tried once more.
  void appUpdated() {
    failed.clear();
    failedParts.clear();
  }

  /// Finishes the next song, like the worker does, if the job may run now. Returns its id. A
  /// fill-in gets its asked-for parts' versions with the [extras] values; a part without a value
  /// fails (see [failedParts]).
  int? finishNext() {
    if (!isRunning) return null;
    final id = pending.removeAt(0);
    final parts = fillIns.remove(id);
    if (parts == null) {
      _waitingFillIns.remove(id);
    } else {
      _waitingFillIns.add(id);
    }
    if (parts != null && parts.contains(FillInPart.length)) {
      if (results[id] == null) {
        failedParts[id] = {...FillInPart.values};
      } else {
        waitingResults[id] = _wholeSong(id, results[id]!);
      }
      _emit();
      return id;
    }
    if (parts != null) {
      waitingResults[id] = PhoneAnalysis(
        mediaStoreId: id,
        result: null,
        extras: _extrasFor(
          id,
          isSung: true,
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
      failed.remove(id);
      waitingResults[id] = _wholeSong(id, result);
    }
    _emit();
    return id;
  }

  PhoneAnalysis _wholeSong(int id, SongAnalysisResult result) => PhoneAnalysis(
    mediaStoreId: id,
    result: result,
    extras: _extrasFor(
      id,
      isSung: result.hasVocals,
      language: true,
      tempoKey: true,
      loudness: true,
    ),
  );

  /// Like the worker: each asked-for part gets the detector's version (0 when there is none) and
  /// the [extras] values. A part without a value (a language only for sung songs) gets version 0
  /// and goes to [failedParts].
  SongExtras _extrasFor(
    int id, {
    required bool isSung,
    required bool language,
    required bool tempoKey,
    required bool loudness,
  }) {
    final made = extras[id] ?? SongExtras.none;
    bool worked(bool asked, int version, Object? value, FillInPart part) {
      if (!asked || version <= 0) return false;
      if (value != null) return true;
      (failedParts[id] ??= {}).add(part);
      return false;
    }

    final hasLanguage = isSung
        ? worked(
            language,
            versions.language,
            made.languageCode,
            FillInPart.language,
          )
        : language && versions.language > 0;
    final hasTempoKey = worked(
      tempoKey,
      versions.tempoKey,
      made.bpm,
      FillInPart.tempoKey,
    );
    final hasLoudness = worked(
      loudness,
      versions.loudness,
      made.loudnessLufs,
      FillInPart.loudness,
    );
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
  Future<void> startAgain(List<int> mediaStoreIds, {required bool onlyWhileCharging}) async {
    if (pending.length == fillIns.length) {
      doneCount = 0;
      totalCount = 0;
    }
    final fresh = [
      for (final id in mediaStoreIds.toSet())
        if (!pending.contains(id) || fillIns.containsKey(id)) id,
    ];
    pending.removeWhere(fresh.contains);
    fresh.forEach(fillIns.remove);
    pending.addAll(fresh);
    totalCount += fresh.length;
    this.onlyWhileCharging = onlyWhileCharging;
    isPaused = false;
    _emit();
  }

  @override
  Future<void> startFillIn({
    required List<int> lengthIds,
    required List<int> languageIds,
    required List<int> tempoKeyIds,
    required List<int> loudnessIds,
    required bool onlyWhileCharging,
  }) async {
    final known = {...pending, ...failed, ...waitingResults.keys};
    final added = <int, Set<FillInPart>>{};
    void addPart(List<int> ids, FillInPart part) {
      for (final id in ids) {
        if (known.contains(id) || (failedParts[id]?.contains(part) ?? false)) {
          continue;
        }
        (added[id] ??= <FillInPart>{}).add(part);
      }
    }

    addPart(lengthIds, FillInPart.length);
    addPart(languageIds, FillInPart.language);
    addPart(tempoKeyIds, FillInPart.tempoKey);
    addPart(loudnessIds, FillInPart.loudness);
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
  Future<void> setLibrarySongCount(int songCount) async {
    librarySongCount = songCount;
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
  Future<void> remove(List<int> mediaStoreIds) async {
    for (final id in mediaStoreIds) {
      if (!pending.remove(id)) continue;
      if (fillIns.remove(id) == null) totalCount--;
    }
    _emit();
  }

  @override
  Future<void> songFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame}) async {
    failed.removeAll(mediaStoreIds);
    mediaStoreIds.forEach(failedParts.remove);
    if (!isSoundSame) {
      mediaStoreIds.forEach(waitingResults.remove);
      await remove(mediaStoreIds);
    }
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
enum FillInPart { language, tempoKey, loudness, length }
