import 'models.dart';

/// The background song analysis job (Kotlin, WorkManager). It keeps running when the app is in
/// the background or closed, and goes on after a restart or reboot. Analysed songs wait on the
/// Kotlin side until the app takes them ([takeResults]) and says they are saved
/// ([confirmResults]).
abstract interface class AnalysisJobService {
  /// Adds songs to the job and schedules it. Songs already waiting, analysed but not yet taken,
  /// or known to fail are skipped. [onlyWhileCharging] replaces the charging rule.
  Future<void> start(
    List<int> mediaStoreIds, {
    required bool onlyWhileCharging,
  });

  /// The user wants these songs analysed again: each gets a full analysis, also one that failed or
  /// that waited for a fill-in only. Ends a pause. A failure stays noted until the song is
  /// analysed, so after [cancel] it is as before.
  Future<void> startAgain(List<int> mediaStoreIds, {required bool onlyWhileCharging});

  /// Adds fill-ins for songs that already have their tags: [languageIds] are sung songs that need
  /// their language, [tempoKeyIds] need BPM and key, [loudnessIds] need their loudness measured
  /// (imported songs too), [lengthIds] have no length, which only a whole analysis measures: their
  /// results have all tags again. They don't count in the run's counts
  /// ([AnalysisJobStatus.fillInCount] instead). Skips songs as [start] does.
  Future<void> startFillIn({
    required List<int> lengthIds,
    required List<int> languageIds,
    required List<int> tempoKeyIds,
    required List<int> loudnessIds,
    required bool onlyWhileCharging,
  });

  /// The language, BPM/key and loudness detectors this build has.
  Future<AnalysisPartVersions> partVersions();

  Future<void> setOnlyWhileCharging(bool onlyWhileCharging);

  /// Songs in the library, as Home counts them, so the job's notification shows the same
  /// "72 of 75 songs analysed" as Home.
  Future<void> setLibrarySongCount(int songCount);

  /// Stops after the current song; nothing runs until [resume].
  Future<void> pause();

  Future<void> resume();

  /// Stops the job and forgets the waiting songs. Analysed songs not yet taken stay.
  Future<void> cancel();

  /// Takes these songs out of the queue: they got their tags another way (a restored backup).
  /// Every other waiting song, and a pause, stay as they are.
  Future<void> remove(List<int> mediaStoreIds);

  /// The files of these songs changed: what failed on the old files may be tried again, and a song
  /// being analysed right now is analysed once more. [isSoundSame] false (another song, a trim, a
  /// song put back): the results of the old files not taken yet are dropped too, and the songs leave
  /// the queue, to be added again with what they need now.
  Future<void> songFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame});

  Future<AnalysisJobStatus> status();

  /// Every status change while the app runs.
  Stream<AnalysisJobStatus> get statuses;

  /// Up to [maxCount] analysed songs, oldest first.
  Future<List<PhoneAnalysis>> takeResults(int maxCount);

  /// The app saved these songs: the job forgets them.
  Future<void> confirmResults(List<int> mediaStoreIds);
}
