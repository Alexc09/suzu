import 'dart:async';

import '../../data/analysis/analysis_running.dart';
import '../../data/analysis/phone_analysis_writer.dart';
import '../../data/queries/analysis_queries.dart';
import '../../platform/analysis_job_service.dart';
import '../../platform/models.dart';

/// What the user asked for (the AI switch and Settings' analysis choice).
enum AnalysisWish { aiOff, notNow, onlyWhileCharging, now }

/// Runs on-phone song analysis for the app: hands the songs without tags to the background job,
/// saves its results in batches of `analysis.saveBatchSongCount` (so screens redraw per batch,
/// not per song), and turns the job's status into [AnalysisProgress] for the screens.
class AnalysisJobController implements AnalysisProgressSource {
  AnalysisJobController({
    required this._service,
    required this._writer,
    required this._queries,
    required this._presentSongCount,
    required int saveBatchSongCount,
    required this._onResultsSaved,
  }) : _batchSize = saveBatchSongCount;

  final AnalysisJobService _service;
  final PhoneAnalysisWriter _writer;
  final AnalysisQueries _queries;
  final Future<int> Function() _presentSongCount;
  final int _batchSize;
  final void Function() _onResultsSaved;

  final _progress = StreamController<AnalysisProgress>.broadcast();
  StreamSubscription<AnalysisJobStatus>? _statusSubscription;
  AnalysisJobStatus _status = AnalysisJobStatus.idle;
  AnalysisWish _wish = AnalysisWish.notNow;
  int _songCount = 0;
  int _savedCount = 0;
  AnalysisProgress _current = AnalysisProgress.done;
  bool _isDraining = false;
  bool _isDrainWanted = false;
  bool _isDisposed = false;
  Future<void> _queue = Future.value();

  AnalysisProgress get current => _current;

  @override
  Stream<AnalysisProgress> watchProgress() async* {
    yield _current;
    yield* _progress.stream;
  }

  /// Listens to the job and saves the results that waited while the app was closed.
  Future<void> start() async {
    _statusSubscription = _service.statuses.listen(_onStatus);
    await _refreshCounts();
    // Saves everything that waited while the app was closed, even part of a batch.
    await _drain(isEverythingWanted: true);
    _onStatus(await _service.status());
  }

  /// Follows the user's choice: queues the songs without tags, or stops the job.
  Future<void> apply(AnalysisWish wish) => _serial(() async {
    _wish = wish;
    switch (wish) {
      case AnalysisWish.aiOff || AnalysisWish.notNow:
        await _service.cancel();
      case AnalysisWish.onlyWhileCharging || AnalysisWish.now:
        await _service.start(
          await _queries.presentMediaStoreIdsWithoutAnalysis(),
          onlyWhileCharging: wish == AnalysisWish.onlyWhileCharging,
        );
    }
    await _refreshCounts();
    _publish();
  });

  /// The library changed (a scan found new or removed songs): queue the new ones.
  Future<void> songsChanged() => apply(_wish);

  Future<void> pause() => _service.pause();

  Future<void> resume() => _service.resume();

  Future<void> dispose() async {
    _isDisposed = true;
    await _statusSubscription?.cancel();
    await _progress.close();
  }

  void _onStatus(AnalysisJobStatus status) {
    if (_isDisposed) return;
    _status = status;
    _publish();
    final waiting = status.waitingResultCount;
    final isFinishedOrStopped = status.activity != AnalysisJobActivity.running;
    if (waiting >= _batchSize || (waiting > 0 && isFinishedOrStopped)) {
      unawaited(_drain());
    }
  }

  /// Saves one batch. Each saved batch changes the job's status, which calls this again while
  /// enough results wait.
  Future<void> _drain({bool isEverythingWanted = false}) async {
    if (_isDraining) {
      _isDrainWanted = true;
      return;
    }
    _isDraining = true;
    try {
      do {
        _isDrainWanted = isEverythingWanted;
        final taken = await _service.takeResults(_batchSize);
        if (taken.isEmpty || _isDisposed) break;
        await _writer.write(taken);
        await _service.confirmResults([
          for (final song in taken) song.mediaStoreId,
        ]);
        await _refreshCounts();
        _onResultsSaved();
        _publish();
      } while (_isDrainWanted && !_isDisposed);
    } finally {
      _isDraining = false;
    }
  }

  Future<void> _refreshCounts() async {
    _songCount = await _presentSongCount();
    _savedCount = await _queries.presentAnalysedSongCount();
  }

  void _publish() {
    if (_isDisposed) return;
    final next = progressOf(
      status: _status,
      wish: _wish,
      songCount: _songCount,
      savedCount: _savedCount,
    );
    if (next == _current) return;
    _current = next;
    _progress.add(next);
  }

  Future<void> _serial(Future<void> Function() work) =>
      _queue = _queue.then((_) => work());
}

/// The screens' view of the job. While a run goes on, every song not still waiting counts as
/// analysed (saved, waiting to be saved, or failed). When the job is idle, saved songs, waiting
/// results and failed songs count.
AnalysisProgress progressOf({
  required AnalysisJobStatus status,
  required AnalysisWish wish,
  required int songCount,
  required int savedCount,
}) {
  int clamp(int count) => count.clamp(0, songCount);
  if (wish == AnalysisWish.aiOff) return AnalysisProgress.done;
  final duringRun = clamp(songCount - status.remainingCount);
  return switch (status.activity) {
    AnalysisJobActivity.running => AnalysisProgress(
      activity: AnalysisActivity.running,
      analysedCount: duringRun,
      songCount: songCount,
    ),
    AnalysisJobActivity.waitingForCharging => AnalysisProgress(
      activity: AnalysisActivity.waitingForCharging,
      analysedCount: duringRun,
      songCount: songCount,
    ),
    AnalysisJobActivity.paused => AnalysisProgress(
      activity: AnalysisActivity.notRunning,
      analysedCount: duringRun,
      songCount: songCount,
      isPausedByUser: true,
    ),
    AnalysisJobActivity.idle => () {
      final analysed = clamp(
        savedCount + status.waitingResultCount + status.failedCount,
      );
      final isLeftOver = wish == AnalysisWish.notNow && analysed < songCount;
      return AnalysisProgress(
        activity: isLeftOver
            ? AnalysisActivity.notRunning
            : AnalysisActivity.done,
        analysedCount: analysed,
        songCount: songCount,
      );
    }(),
  };
}
