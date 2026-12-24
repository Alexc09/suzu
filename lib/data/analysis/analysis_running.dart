import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';

/// What on-phone song analysis is doing (design items 8–10).
enum AnalysisActivity {
  /// Songs are being analysed now (or will be in a moment).
  running,

  /// The user chose "Only while charging" and the phone is not charging.
  waitingForCharging,

  /// Songs are left, but analysis is not wanted now: the user chose "Not now" or paused it.
  notRunning,

  /// Every song is analysed (or could not be), or the AI features are off.
  done,
}

/// How far on-phone analysis is. Counts cover the present songs of the library: songs with tags
/// from any source (imported or made on the phone) count as analysed.
@immutable
class AnalysisProgress {
  const AnalysisProgress({
    required this.activity,
    required this.analysedCount,
    required this.songCount,
    this.isPausedByUser = false,
    this.minutesLeft,
  });

  static const AnalysisProgress done = AnalysisProgress(
    activity: AnalysisActivity.done,
    analysedCount: 0,
    songCount: 0,
  );

  final AnalysisActivity activity;

  /// Songs analysed so far, including songs analysed but not yet saved (they are saved in
  /// batches) and songs that could not be analysed.
  final int analysedCount;

  /// Present songs in the library.
  final int songCount;

  /// True when the user paused analysis in Settings (then [activity] is
  /// [AnalysisActivity.notRunning]).
  final bool isPausedByUser;

  /// How long it still takes with the app open, already rounded for the screen (0 = less than a
  /// minute). Null while running: not known yet. In every other [activity] no time is shown.
  final int? minutesLeft;

  /// Also true while the AI features are off ([activity] is then [AnalysisActivity.done]).
  bool get hasSongsLeft => analysedCount < songCount;

  bool get isRunning => activity == AnalysisActivity.running;

  /// Home's indicator and the Styles card show only while analysing or waiting for charging.
  bool get isActive =>
      activity == AnalysisActivity.running || activity == AnalysisActivity.waitingForCharging;

  @override
  bool operator ==(Object other) =>
      other is AnalysisProgress &&
      other.activity == activity &&
      other.analysedCount == analysedCount &&
      other.songCount == songCount &&
      other.isPausedByUser == isPausedByUser &&
      other.minutesLeft == minutesLeft;

  @override
  int get hashCode => Object.hash(activity, analysedCount, songCount, isPausedByUser, minutesLeft);

  @override
  String toString() =>
      'AnalysisProgress($activity, $analysedCount of $songCount'
      '${isPausedByUser ? ', paused' : ''}'
      '${minutesLeft == null ? '' : ', $minutesLeft min left'})';
}

/// Where screens read the analysis progress from. lib/app fills it in with the real job.
abstract interface class AnalysisProgressSource {
  /// The current value first, then every change.
  Stream<AnalysisProgress> watchProgress();

  /// The MediaStore ids of the present songs without tags whose analysis failed: the current ones
  /// first, then every change.
  Stream<Set<int>> watchFailedSongs();
}

/// What screens may ask of the analysis job. lib/app fills it in; the default does nothing.
abstract interface class AnalysisControls {
  /// Home's "Start now": analyse now without waiting for charging (turns "Only while charging"
  /// off, design item 8).
  Future<void> startWithoutCharging();

  /// Undo of "Start now": wait for charging again.
  Future<void> waitForCharging();

  /// Settings' "Pause song analysis": stops after the current song; nothing runs until [resume].
  Future<void> pause();

  Future<void> resume();

  /// How many songs [reanalyseAll] would analyse.
  Future<int> reanalysableSongCount();

  /// Settings' "Re-analyse library": analyses every song again, also those that failed or have no
  /// tags yet, but not those with imported tags, which stay. New results replace the old guesses;
  /// the user's tag fixes are kept apart and always win. Runs only when the user wants analysis
  /// (now or while charging). Ends a pause, and returns whether there was one.
  Future<bool> reanalyseAll();

  /// Cancel of [reanalyseAll]: stops the job; songs it did not reach keep their tags. Songs
  /// without tags are queued again as usual, paused when [isPausedAgain].
  Future<void> stopReanalysis({required bool isPausedAgain});

  /// A restored backup brought the tags of these songs (MediaStore ids): they
  /// are not analysed again, and Home, the mixes and Search reload.
  Future<void> resultsRestored(List<int> mediaStoreIds);

  /// The files of these songs changed, so what failed on the old files may be tried again. Call it
  /// after the file changed and before the library does: the change of the songs table queues what
  /// the songs need now. [isSoundSame] false (another song, a trim, a song put back): once this is
  /// done, no result of the old files is saved any more. Never throws.
  Future<void> songFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame});

  /// Queues the songs that need it, where no change of the songs table does.
  Future<void> queueSongs();
}

class _NoAnalysis implements AnalysisProgressSource, AnalysisControls {
  const _NoAnalysis();

  @override
  Stream<AnalysisProgress> watchProgress() => Stream.value(AnalysisProgress.done);

  @override
  Stream<Set<int>> watchFailedSongs() => Stream.value(const {});

  @override
  Future<void> startWithoutCharging() async {}

  @override
  Future<void> waitForCharging() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<int> reanalysableSongCount() async => 0;

  @override
  Future<bool> reanalyseAll() async => false;

  @override
  Future<void> stopReanalysis({required bool isPausedAgain}) async {}

  @override
  Future<void> resultsRestored(List<int> mediaStoreIds) async {}

  @override
  Future<void> songFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame}) async {}

  @override
  Future<void> queueSongs() async {}
}

/// Overridden by lib/app with the real analysis job.
final analysisProgressSourceProvider = Provider<AnalysisProgressSource>(
  (ref) => const _NoAnalysis(),
);

/// Overridden by lib/app with the real analysis job.
final analysisControlsProvider = Provider<AnalysisControls>((ref) => const _NoAnalysis());

/// The analysis progress, following every change. [AnalysisProgress.done] until the job says
/// otherwise.
final analysisProgressProvider = StreamProvider<AnalysisProgress>(
  (ref) => ref.watch(analysisProgressSourceProvider).watchProgress(),
);

/// The songs that could not be analysed, by MediaStore id, following every change.
final failedAnalysisProvider = StreamProvider<Set<int>>(
  (ref) => ref.watch(analysisProgressSourceProvider).watchFailedSongs(),
);

/// Whether the phone analyses songs right now ("84 songs so far" on the Styles screens).
final isAnalysisRunningProvider = Provider<bool>(
  (ref) => ref.watch(analysisProgressProvider).value?.isRunning ?? false,
);

/// Ticks when the songs' tags change, so everything that is built from them (Home, sound mixes,
/// Your stats, Search, the car) loads again: after each batch of new on-phone tags, after an import
/// or a restore (the sound repository is invalidated before those ticks), and after each tag fix of
/// the user and its Undo.
final analysisResultsRevisionProvider = NotifierProvider<AnalysisResultsRevision, int>(
  AnalysisResultsRevision.new,
);

class AnalysisResultsRevision extends Notifier<int> {
  @override
  int build() {
    final db = ref.watch(databaseProvider);
    final fixes = db
        .tableUpdates(TableUpdateQuery.onAllTables([db.labelFixes, db.tagFamilyFixes]))
        .listen((_) => bump());
    ref.onDispose(() => unawaited(fixes.cancel()));
    return 0;
  }

  void bump() => state++;
}
