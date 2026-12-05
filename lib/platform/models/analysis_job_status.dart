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
    required this.failedCount,
  });

  static const AnalysisJobStatus idle = AnalysisJobStatus(
    activity: AnalysisJobActivity.idle,
    doneCount: 0,
    totalCount: 0,
    waitingResultCount: 0,
    failedCount: 0,
  );

  final AnalysisJobActivity activity;

  /// Songs finished in this run (analysed or failed).
  final int doneCount;

  /// Songs in this run; [remainingCount] of them still wait.
  final int totalCount;

  /// Analysed songs the app has not taken and saved yet.
  final int waitingResultCount;

  /// Songs that could not be analysed, ever (they are not retried).
  final int failedCount;

  int get remainingCount => totalCount - doneCount;

  @override
  bool operator ==(Object other) =>
      other is AnalysisJobStatus &&
      other.activity == activity &&
      other.doneCount == doneCount &&
      other.totalCount == totalCount &&
      other.waitingResultCount == waitingResultCount &&
      other.failedCount == failedCount;

  @override
  int get hashCode => Object.hash(
    activity,
    doneCount,
    totalCount,
    waitingResultCount,
    failedCount,
  );

  @override
  String toString() =>
      'AnalysisJobStatus($activity, $doneCount of $totalCount, '
      '$waitingResultCount waiting, $failedCount failed)';
}

/// One song analysed by the background job.
@immutable
class PhoneAnalysis {
  const PhoneAnalysis({required this.mediaStoreId, required this.result});

  final int mediaStoreId;
  final SongAnalysisResult result;
}
