import 'package:flutter/foundation.dart';

import 'song_analysis_result.dart';

/// What the background analysis job is doing.
enum AnalysisJobActivity {
  /// Nothing waits to be analysed.
  idle,

  /// Analysing, or about to start.
  running,

  /// Songs wait, but the job only runs while charging and the phone is not charging.
  waitingForCharging,

  /// Songs wait, but the user paused the job.
  paused,
}

/// The background analysis job's status, as the Kotlin side reports it.
@immutable
class AnalysisJobStatus {
  const AnalysisJobStatus({
    required this.activity,
    required this.doneCount,
    required this.totalCount,
    required this.waitingResultCount,
    required this.failedIds,
    this.fillInCount = 0,
    this.waitingFillInCount = 0,
    this.minutesLeft,
  });

  static const AnalysisJobStatus idle = AnalysisJobStatus(
    activity: AnalysisJobActivity.idle,
    doneCount: 0,
    totalCount: 0,
    waitingResultCount: 0,
    failedIds: {},
  );

  final AnalysisJobActivity activity;

  /// Songs finished in this run (analysed or failed).
  final int doneCount;

  /// Songs in this run; [remainingCount] of them still wait.
  final int totalCount;

  /// Analysed songs the app has not taken and saved yet.
  final int waitingResultCount;

  /// MediaStore ids of the songs whose analysis failed; not tried again until the app is updated or
  /// their file changes. Also songs that are gone from the phone or have tags of an earlier analysis.
  final Set<int> failedIds;

  /// Songs that have their tags and wait only for language, BPM/key, loudness or length. Not part of
  /// [doneCount] or [totalCount].
  final int fillInCount;

  /// Fill-ins analysed but not taken yet; part of [waitingResultCount].
  final int waitingFillInCount;

  /// How long the full analyses still take with the app open, rounded by the Kotlin job for the
  /// screen (0 = less than a minute). Null while not known yet, and whenever the job is not running.
  final int? minutesLeft;

  /// Full analyses (songs without tags) still waiting.
  int get remainingCount => totalCount - doneCount;

  /// Analysed songs without tags yet that wait to be saved (fill-ins left out).
  int get waitingFullResultCount => waitingResultCount - waitingFillInCount;

  @override
  bool operator ==(Object other) =>
      other is AnalysisJobStatus &&
      other.activity == activity &&
      other.doneCount == doneCount &&
      other.totalCount == totalCount &&
      other.waitingResultCount == waitingResultCount &&
      setEquals(other.failedIds, failedIds) &&
      other.fillInCount == fillInCount &&
      other.waitingFillInCount == waitingFillInCount &&
      other.minutesLeft == minutesLeft;

  @override
  int get hashCode => Object.hash(
    activity,
    doneCount,
    totalCount,
    waitingResultCount,
    Object.hashAllUnordered(failedIds),
    fillInCount,
    waitingFillInCount,
    minutesLeft,
  );

  @override
  String toString() =>
      'AnalysisJobStatus($activity, $doneCount of $totalCount, '
      '$waitingResultCount waiting, ${failedIds.length} failed, '
      '$fillInCount fill-ins, $waitingFillInCount fill-ins waiting, $minutesLeft min left)';
}

/// One song analysed by the background job: all its tags ([result] set), or only a fill-in of
/// language, BPM/key or loudness for a song that already has its tags ([result] null). A fill-in of the
/// length is a whole analysis again.
@immutable
class PhoneAnalysis {
  const PhoneAnalysis({
    required this.mediaStoreId,
    required this.result,
    this.extras = SongExtras.none,
  });

  final int mediaStoreId;
  final SongAnalysisResult? result;
  final SongExtras extras;
}

/// Language, BPM, key and loudness of one song. A version is the detector's version when that part
/// was worked out (an empty value then means "not sung", "could not tell" or "silent"), or 0 when
/// it was not.
@immutable
class SongExtras {
  const SongExtras({
    this.languageVersion = 0,
    this.languageCode,
    this.languageProbability,
    this.tempoKeyVersion = 0,
    this.bpm,
    this.bpmConfidence,
    this.musicalKey,
    this.keyStrength,
    this.loudnessVersion = 0,
    this.loudnessLufs,
  });

  static const SongExtras none = SongExtras();

  final int languageVersion;

  /// Whisper language code (`ja`); null for instrumental songs.
  final String? languageCode;
  final double? languageProbability;
  final int tempoKeyVersion;
  final double? bpm;
  final double? bpmConfidence;

  /// `Eb major`.
  final String? musicalKey;
  final double? keyStrength;

  /// The EBU R128 loudness meter's version; 0 = not measured.
  final int loudnessVersion;

  /// Integrated loudness in LUFS; null when silent or not measurable.
  final double? loudnessLufs;
}

/// The language, BPM/key and loudness detectors this build has; 0 = none.
@immutable
class AnalysisPartVersions {
  const AnalysisPartVersions({
    required this.language,
    required this.tempoKey,
    this.loudness = 0,
  });

  static const AnalysisPartVersions none = AnalysisPartVersions(
    language: 0,
    tempoKey: 0,
  );

  final int language;
  final int tempoKey;
  final int loudness;
}
