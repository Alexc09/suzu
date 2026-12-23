import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/chords/chords_repository.dart';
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
/// user leaves the chords or another song starts. Read at the app's start: it then also gets and
/// saves the chords that finished while the app was closed.
class ChordAnalysisController extends Notifier<Map<ChordJob, ChordJobState>> {
  @override
  Map<ChordJob, ChordJobState> build() {
    final service = ref.watch(chordServiceProvider);
    final events = service.events.listen(_onEvent);
    ref.onDispose(events.cancel);
    unawaited(_startEvents(service));
    return const {};
  }

  Future<void> _startEvents(ChordService service) async {
    try {
      await service.startEvents();
    } on Object catch (error, stack) {
      debugPrint('Chords: could not ask for the events: $error\n$stack');
    }
  }

  /// The length of each song when its analysis started.
  final Map<ChordJob, int> _songDurationsMs = {};

  /// Only when the user asks. Does nothing while the same analysis runs. Nothing stops it once
  /// started (design §1i): its result is saved also when the user picks the other model.
  Future<void> analyse(int songId, ChordModel model) async {
    final ChordJob job = (songId: songId, model: model);
    if (state[job] is ChordJobRunning) return;
    // At the end of the line, also when it was there before.
    state = {...state}..remove(job);
    _set(job, const ChordJobRunning(0));
    try {
      final song = (await ref.read(libraryRepositoryProvider).songsByIds([songId])).single;
      _songDurationsMs[job] = song.durationMs;
      await ref
          .read(chordServiceProvider)
          .analyse(
            songId: songId,
            uri: '$mediaStoreAudioUriBase/${song.mediaStoreId}',
            title: song.title,
            model: model,
          );
    } on Object catch (error, stack) {
      _fail(job, error, stack);
    }
  }

  Future<void> _onEvent(ChordAnalysisEvent event) async {
    final ChordJob job = (songId: event.songId, model: event.model);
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

  /// Returns the length of the song that the chords are for.
  Future<int> _save(ChordJob job, SongChords result) {
    final startMs = _songDurationsMs.remove(job) ?? 0;
    final library = ref.read(libraryRepositoryProvider);
    final chords = ref.read(chordsRepositoryProvider);
    // One transaction, so no trim comes between the look at the length and the save.
    return ref.read(databaseProvider).transaction(() async {
      final nowMs = (await library.songsByIds([job.songId])).single.durationMs;
      // Trimmed since the start: these are the uncut song's chords, however short the cut.
      if (startMs > 0 && nowMs > 0 && nowMs != startMs) return startMs;
      // Not known when it started: it may be by now.
      final durationMs = startMs > 0 ? startMs : nowMs;
      await chords.save(job.songId, result, songDurationMs: durationMs);
      return durationMs;
    });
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
