import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../data/chords/chords_repository.dart';
import '../../../data/providers.dart' hide clockProvider;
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
  const ChordJobRunning(this.progress, {this.timeLeft});

  /// 0 to 1.
  final double progress;

  /// Null until the phone's speed with this song is known.
  final Duration? timeLeft;

  @override
  bool operator ==(Object other) =>
      other is ChordJobRunning && other.progress == progress && other.timeLeft == timeLeft;

  @override
  int get hashCode => Object.hash(progress, timeLeft);
}

/// The user pressed Stop. Nothing starts it again but the user.
final class ChordJobStopped extends ChordJobState {
  const ChordJobStopped();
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

  /// Each song when its analysis started; its length is 0 when it was not known.
  final Map<ChordJob, ({int mediaStoreId, int durationMs})> _startedSongs = {};

  /// These files have another sound now (a trim, a song put back), and the phone has already begun
  /// again with those it works on: their chords are for the length the song has when they come.
  void songsStartedAgain(List<int> mediaStoreIds) => _startedSongs.updateAll(
    (_, song) => mediaStoreIds.contains(song.mediaStoreId)
        ? (mediaStoreId: song.mediaStoreId, durationMs: 0)
        : song,
  );

  /// Only when the user asks. Does nothing while the same analysis runs. Only [stop] ends it early:
  /// its result is saved also when the user picks the other model.
  Future<void> analyse(int songId, ChordModel model) async {
    final ChordJob job = (songId: songId, model: model);
    if (state[job] is ChordJobRunning) return;
    // At the end of the line, also when it was there before.
    state = {...state}..remove(job);
    _paces.remove(job);
    _set(job, const ChordJobRunning(0));
    try {
      final song = (await ref.read(libraryRepositoryProvider).songsByIds([songId])).single;
      // Stopped before the phone knew of it.
      if (!ref.mounted || state[job] is! ChordJobRunning) return;
      _startedSongs[job] = (mediaStoreId: song.mediaStoreId, durationMs: song.durationMs);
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

  /// Ends the work on the song's chords, both models. What is worked out so far is lost.
  Future<void> stop(int songId) async {
    try {
      await ref.read(chordServiceProvider).cancel(songId: songId);
    } on Object catch (error, stack) {
      debugPrint('Chords of song $songId go on, they could not be stopped: $error\n$stack');
      return;
    }
    if (!ref.mounted) return;
    state = {
      for (final MapEntry(key: job, value: jobState) in state.entries)
        job: job.songId == songId && jobState is ChordJobRunning
            ? const ChordJobStopped()
            : jobState,
    };
  }

  /// How fast each analysis goes. Only the time between two steps of the same one counts, because
  /// others may run in between.
  final Map<ChordJob, _Pace> _paces = {};
  ({ChordJob job, DateTime at, double progress})? _lastStep;

  Duration? _timeLeft(ChordJob job, double progress) {
    final now = ref.read(clockProvider).now();
    final last = _lastStep;
    _lastStep = (job: job, at: now, progress: progress);
    if (last != null && last.job == job && progress > last.progress) {
      (_paces[job] ??= _Pace()).add(now.difference(last.at), progress - last.progress);
    }
    return _paces[job]?.timeFor(1 - progress);
  }

  Future<void> _onEvent(ChordAnalysisEvent event) async {
    final ChordJob job = (songId: event.songId, model: event.model);
    switch (event) {
      case ChordAnalysisProgress(:final progress):
        // Sent just before the stop.
        if (state[job] is ChordJobStopped) return;
        final done = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
        _set(job, ChordJobRunning(done, timeLeft: _timeLeft(job, done)));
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
    final startMs = _startedSongs.remove(job)?.durationMs ?? 0;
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
    _startedSongs.remove(job);
    debugPrint('Chords of song ${job.songId} (${job.model.name}): $error\n$stack');
    if (ref.mounted) _set(job, const ChordJobFailed());
  }

  void _set(ChordJob job, ChordJobState jobState) => state = {...state, job: jobState};
}

/// The speed of one analysis so far.
class _Pace {
  Duration _time = Duration.zero;
  double _work = 0;

  /// Before this part of the song is done, the speed is a guess.
  static const double _knownFrom = 0.02;

  void add(Duration time, double work) {
    _time += time;
    _work += work;
  }

  Duration? timeFor(double work) => _work < _knownFrom ? null : _time * (work / _work);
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
