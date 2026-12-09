import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/chords/chords_repository.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/providers.dart';
import '../../../platform/chord_service.dart';
import '../../../platform/models.dart' show mediaStoreAudioUriBase;
import '../../../platform/providers.dart';

/// One analysis: a song can have one for each model.
typedef ChordJob = ({int songId, ChordModel model});

/// Where an analysis stands.
@immutable
sealed class ChordJobState {
  const ChordJobState();
}

final class ChordJobRunning extends ChordJobState {
  const ChordJobRunning(this.progress);

  /// 0 to 1.
  final double progress;

  @override
  bool operator ==(Object other) => other is ChordJobRunning && other.progress == progress;

  @override
  int get hashCode => progress.hashCode;
}

final class ChordJobFailed extends ChordJobState {
  const ChordJobFailed();
}

/// The result is in the database. The view may need a moment to read it.
final class ChordJobSaved extends ChordJobState {
  const ChordJobSaved({required this.songDurationMs});

  /// A song that was trimmed since then is not analysed any more.
  final int songDurationMs;
}

/// Starts analyses and saves their results. App-wide, so an analysis goes on and is saved when the
/// user leaves the chords or another song starts.
class ChordAnalysisController extends Notifier<Map<ChordJob, ChordJobState>> {
  @override
  Map<ChordJob, ChordJobState> build() {
    final events = ref.watch(chordServiceProvider).events.listen(_onEvent);
    ref
      ..onDispose(events.cancel)
      ..listen(chordsSettingsProvider.select((settings) => settings.model), (_, model) {
        if (model == ChordModel.fast) _stopDetailedWithoutPick();
      });
    return const {};
  }

  /// The length of each song when its analysis started.
  final Map<ChordJob, int> _songDurationsMs = {};

  /// Stopped by the user. News that was already on its way is thrown away.
  final Set<ChordJob> _stopped = {};

  /// Only when the user asks. Does nothing while the same analysis runs.
  Future<void> analyse(int songId, ChordModel model) async {
    final ChordJob job = (songId: songId, model: model);
    if (state[job] is ChordJobRunning) return;
    _stopped.remove(job);
    // At the end of the line, also when it was there before.
    state = {...state}..remove(job);
    _set(job, const ChordJobRunning(0));
    try {
      final song = (await ref.read(libraryRepositoryProvider).songsByIds([songId])).single;
      if (_stopped.contains(job)) return;
      _songDurationsMs[job] = song.durationMs;
      await ref
          .read(chordServiceProvider)
          .analyse(
            songId: songId,
            uri: '$mediaStoreAudioUriBase/${song.mediaStoreId}',
            model: model,
          );
    } on Object catch (error, stack) {
      _fail(job, error, stack);
    }
  }

  /// Stops the song's running and waiting work and throws it away. Saved chords stay.
  Future<void> stop(int songId) async {
    final jobs = [
      for (final MapEntry(key: job, value: jobState) in state.entries)
        if (job.songId == songId && jobState is ChordJobRunning) job,
    ];
    if (jobs.isEmpty) return;
    _stopped.addAll(jobs);
    jobs.forEach(_songDurationsMs.remove);
    state = {...state}..removeWhere((job, _) => jobs.contains(job));
    await ref.read(chordServiceProvider).cancel(songId: songId);
  }

  /// The setting was changed to Fast: only songs picked as Detailed go on.
  Future<void> _stopDetailedWithoutPick() async {
    final songIds = [
      for (final MapEntry(key: job, value: jobState) in state.entries)
        if (job.model == ChordModel.detailed && jobState is ChordJobRunning) job.songId,
    ];
    for (final songId in songIds) {
      final pick = await ref.read(chordsRepositoryProvider).pickOf(songId);
      if (!ref.mounted) return;
      // The user can have changed it back meanwhile.
      if (ref.read(chordsSettingsProvider).model != ChordModel.fast) return;
      if (pick != ChordModel.detailed) await stop(songId);
      if (!ref.mounted) return;
    }
  }

  Future<void> _onEvent(ChordAnalysisEvent event) async {
    final ChordJob job = (songId: event.songId, model: event.model);
    if (_stopped.contains(job)) return;
    switch (event) {
      case ChordAnalysisProgress(:final progress):
        _set(job, ChordJobRunning(progress.isFinite ? progress.clamp(0.0, 1.0) : 0));
      case ChordAnalysisFailed(:final reason):
        _fail(job, StateError('Chord analysis failed: $reason'), StackTrace.current);
      case ChordAnalysisFinished(:final result):
        try {
          final durationMs = await _save(job, result);
          if (ref.mounted) _set(job, ChordJobSaved(songDurationMs: durationMs));
        } on Object catch (error, stack) {
          _fail(job, error, stack);
        }
    }
  }

  /// Returns the song's length that was saved with the chords.
  Future<int> _save(ChordJob job, SongChords result) async {
    final durationMs =
        _songDurationsMs.remove(job) ??
        (await ref.read(libraryRepositoryProvider).songsByIds([job.songId])).single.durationMs;
    await ref.read(chordsRepositoryProvider).save(job.songId, result, songDurationMs: durationMs);
    return durationMs;
  }

  /// The screen says that it failed and offers to try again; the log says why.
  void _fail(ChordJob job, Object error, StackTrace stack) {
    _songDurationsMs.remove(job);
    debugPrint('Chords of song ${job.songId} (${job.model.name}): $error\n$stack');
    if (ref.mounted) _set(job, const ChordJobFailed());
  }

  void _set(ChordJob job, ChordJobState jobState) => state = {...state, job: jobState};
}

/// Whether another song is worked on before [job]: one at a time in the order asked, Fast first (as
/// Kotlin's ChordJobs).
bool isChordJobWaiting(Map<ChordJob, ChordJobState> jobs, ChordJob job) {
  final active = [
    for (final MapEntry(:key, :value) in jobs.entries)
      if (value is ChordJobRunning) key,
  ];
  final first =
      active.where((other) => other.model == ChordModel.fast).firstOrNull ?? active.firstOrNull;
  return first != null && first.songId != job.songId;
}

final chordAnalysisProvider =
    NotifierProvider<ChordAnalysisController, Map<ChordJob, ChordJobState>>(
      ChordAnalysisController.new,
    );
