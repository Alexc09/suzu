import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/current_then_changes.dart';
import '../../data/analysis/analysis_running.dart';
import '../../data/analysis/phone_analysis_writer.dart';
import '../../data/queries/analysis_queries.dart';
import '../../platform/analysis_job_service.dart';
import '../../platform/models.dart';

/// What the user asked for (the AI switch and Settings' analysis choice).
enum AnalysisWish { aiOff, notNow, onlyWhileCharging, now }

/// Runs on-phone song analysis for the app: hands the songs without tags to the background job,
/// and fill-ins for songs tagged on the phone before its language or BPM/key detector existed
/// (or before a newer one), and for every tagged song (imported ones too) whose loudness was not
/// measured by the current meter, or that has no length; saves the results in batches of up to
/// `analysis.saveBatchSongCount` (so screens redraw per batch, not per song), and turns the job's
/// status into [AnalysisProgress] for the screens. Fill-ins don't count as songs to analyse: those songs already have tags.
class AnalysisJobController implements AnalysisProgressSource {
  AnalysisJobController({
    required this._service,
    required this._writer,
    required this._queries,
    required this._presentSongCount,
    required int saveBatchSongCount,
    required this._onResultsSaved,
    this._cutOffSongIds = _noCutOffSongs,
    this._startScanEnded = _noStartScan,
  }) : _batchSize = saveBatchSongCount;

  static Future<Set<int>> _noCutOffSongs() async => const {};
  static Future<void> _noStartScan() async {}

  final AnalysisJobService _service;
  final PhoneAnalysisWriter _writer;
  final AnalysisQueries _queries;
  final Future<int> Function() _presentSongCount;
  final int _batchSize;

  /// Something was saved. The flag tells whether the sound data ("More like this", the mixes)
  /// changed too; a filled-in loudness, language or BPM/key does not change it.
  final void Function({required bool isSoundDataChanged}) _onResultsSaved;

  /// MediaStore ids of the songs whose save was cut off: what the job finds in such a file is not
  /// the song's, so they are not queued and their results are dropped until they are put back.
  final Future<Set<int>> Function() _cutOffSongIds;

  /// Done when the scan at the app's start has ended, however it ended. Android may have numbered
  /// the songs again while the app was closed, and only that scan tells which results are of a song
  /// that has another MediaStore id now, so none is saved before.
  final Future<void> Function() _startScanEnded;
  bool _mayTakeResults = false;

  final _progress = StreamController<AnalysisProgress>.broadcast();
  final _failedChanges = StreamController<Set<int>>.broadcast();
  StreamSubscription<AnalysisJobStatus>? _statusSubscription;
  AnalysisJobStatus _status = AnalysisJobStatus.idle;
  AnalysisWish _wish = AnalysisWish.notNow;
  int _songCount = 0;
  int? _sentSongCount;
  int _savedCount = 0;

  /// MediaStore ids of the present songs without tags.
  Set<int> _untaggedIds = const {};
  AnalysisProgress _current = AnalysisProgress.done;

  /// The [_untaggedIds] whose analysis failed.
  Set<int> _failedIds = const {};
  bool _isDraining = false;
  bool _isDrainWanted = false;

  /// The songs that [songFilesChanged] named since the last results were asked for.
  final Set<int> _changedSinceTake = {};

  /// The end of the last write of results.
  Future<void> _lastWrite = Future.value();
  bool _isDisposed = false;

  /// The end of the last [_serial] work.
  Future<void> _queue = Future.value();
  AnalysisPartVersions? _versions;

  AnalysisProgress get current => _current;

  @override
  Stream<AnalysisProgress> watchProgress() => currentThenChanges(() => _current, _progress.stream);

  @override
  Stream<Set<int>> watchFailedSongs() =>
      currentThenChanges(() => _failedIds, _failedChanges.stream);

  /// Listens to the job, and saves the results that waited while the app was closed once the start
  /// scan has ended. The progress shows at once.
  Future<void> start() async {
    _statusSubscription = _service.statuses.listen(_onStatus);
    final waitingAreSaved = _saveWaitingAfterStartScan();
    await _refreshCounts();
    _onStatus(await _service.status());
    await waitingAreSaved;
    _onStatus(await _service.status());
  }

  /// Never inside [_serial]: the scan waits for that line ([songFilesChanged]).
  Future<void> _saveWaitingAfterStartScan() async {
    await _startScanEnded();
    _mayTakeResults = true;
    // Everything that waited, even part of a batch.
    await _drain(isEverythingWanted: true);
  }

  /// Follows the user's choice: queues the songs without tags or length, or stops the job. With the
  /// AI features off the job only pauses, so a re-analysis goes on when they are on again: its songs
  /// have tags, so nothing else would queue them.
  Future<void> apply(AnalysisWish wish) => _serial(() async {
    final isBackOn = _wish == AnalysisWish.aiOff && wish != AnalysisWish.aiOff;
    _wish = wish;
    if (isBackOn) await _service.resume();
    await _queueWished();
  });

  /// Part of [_serial] work. On a full phone Android can't note the job: the songs wait for the next start of
  /// the app, and whoever asked (a scan, a restore) goes on.
  Future<void> _queueWished() async {
    try {
      await _sendWish();
    } on Exception catch (error) {
      debugPrint('The analysis job could not be changed: $error');
    }
    await _refreshCounts();
    // Asks for the job's status now instead of waiting for its next report, so Home's indicator
    // shows as soon as the job runs (R1-A05).
    if (!_isDisposed) _status = await _service.status();
    _publish();
  }

  Future<void> _sendWish() async {
    switch (_wish) {
      case AnalysisWish.aiOff:
        await _service.pause();
      case AnalysisWish.notNow:
        await _service.cancel();
      case AnalysisWish.onlyWhileCharging || AnalysisWish.now:
        final onlyWhileCharging = _wish == AnalysisWish.onlyWhileCharging;
        final cutOffIds = await _cutOffSongIds();
        // Songs that left the library must not hold up the others, nor count as songs left.
        final goneIds = await _queries.missingMediaStoreIds();
        if (goneIds.isNotEmpty) await _service.remove(goneIds);
        await _service.start([
          for (final id in await _queries.presentMediaStoreIdsWithoutAnalysis())
            if (!cutOffIds.contains(id)) id,
        ], onlyWhileCharging: onlyWhileCharging);
        await _queueFillIns(onlyWhileCharging: onlyWhileCharging, without: cutOffIds);
    }
  }

  /// Songs tagged on the phone whose language or BPM/key came from an older detector (or none),
  /// and tagged songs of either source whose loudness came from an older meter (or none); also
  /// parts saved empty. Tagged songs without a length are analysed whole, which measures it, but
  /// they have their tags, so they are fill-ins too. The job skips parts that already failed in this
  /// app build.
  /// Instrumental songs have no language to work out, so they are marked done right here.
  Future<void> _queueFillIns({required bool onlyWhileCharging, required Set<int> without}) async {
    final versions = _versions ??= await _service.partVersions();
    var languageIds = const <int>[];
    if (versions.language > 0) {
      await _queries.markPhoneInstrumentalsLanguageDone(versions.language);
      languageIds = await _queries.presentPhoneSungMediaStoreIdsNeedingLanguage(versions.language);
    }
    final tempoKeyIds = versions.tempoKey > 0
        ? await _queries.presentPhoneMediaStoreIdsNeedingTempoKey(versions.tempoKey)
        : const <int>[];
    final loudnessIds = versions.loudness > 0
        ? await _queries.presentMediaStoreIdsNeedingLoudness(versions.loudness)
        : const <int>[];
    List<int> whole(List<int> ids) => [
      for (final id in ids)
        if (!without.contains(id)) id,
    ];
    final lengthIds = await _queries.presentAnalysedMediaStoreIdsWithoutLength();
    if ([lengthIds, languageIds, tempoKeyIds, loudnessIds].every((ids) => ids.isEmpty)) {
      return;
    }
    await _service.startFillIn(
      lengthIds: whole(lengthIds),
      languageIds: whole(languageIds),
      tempoKeyIds: whole(tempoKeyIds),
      loudnessIds: whole(loudnessIds),
      onlyWhileCharging: onlyWhileCharging,
    );
  }

  /// The library changed (a scan found new or removed songs): queue the new ones.
  Future<void> songsChanged() => apply(_wish);

  /// A restored backup gave these songs their tags: they leave the queue, parts a newer detector
  /// should work out again are queued, and the screens reload.
  Future<void> resultsRestored(List<int> mediaStoreIds) async {
    _onResultsSaved(isSoundDataChanged: true);
    await _serial(() => _service.remove(mediaStoreIds));
    await apply(_wish);
  }

  /// See [AnalysisControls.songFilesChanged].
  Future<void> songFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame}) =>
      _serial(() async {
        if (!isSoundSame) _changedSinceTake.addAll(mediaStoreIds);
        await _service.songFilesChanged(mediaStoreIds, isSoundSame: isSoundSame);
        // Results of the old files may be on their way into the database right now.
        if (!isSoundSame) await _lastWrite;
      });

  Future<void> pause() => _service.pause();

  /// The songs that [reanalyseAll] queues: every present song but those with imported tags, which
  /// a phone analysis never replaces, and those whose save was cut off.
  Future<List<int>> _idsToReanalyse() async {
    final cutOffIds = await _cutOffSongIds();
    return [
      for (final id in await _queries.presentMediaStoreIdsToReanalyse())
        if (!cutOffIds.contains(id)) id,
    ];
  }

  Future<int> reanalysableSongCount() async => (await _idsToReanalyse()).length;

  /// Settings' "Re-analyse library": queues every song that can be analysed, also those that failed
  /// before, so new results replace the old guesses (the user's fixes are kept apart and always
  /// win). Ends a pause: true when there was one, for [stopReanalysis]. Nothing is queued unless
  /// the user wants analysis now or while charging.
  Future<bool> reanalyseAll() => _serial(() async {
    if (_wish != AnalysisWish.now && _wish != AnalysisWish.onlyWhileCharging) return false;
    final before = await _service.status();
    await _service.startAgain(
      await _idsToReanalyse(),
      onlyWhileCharging: _wish == AnalysisWish.onlyWhileCharging,
    );
    if (!_isDisposed) _status = await _service.status();
    _publish();
    return before.activity == AnalysisJobActivity.paused;
  });

  /// Cancel of [reanalyseAll]: stops the job (songs it did not reach keep their tags), then
  /// queues what [apply] does, paused again when [isPausedAgain].
  Future<void> stopReanalysis({required bool isPausedAgain}) => _serial(() async {
    await _service.cancel();
    // Before any song is queued, so none starts.
    if (isPausedAgain) await _service.pause();
    await _queueWished();
  });

  Future<void> resume() => _service.resume();

  Future<void> dispose() async {
    _isDisposed = true;
    await _statusSubscription?.cancel();
    await _progress.close();
    await _failedChanges.close();
  }

  void _onStatus(AnalysisJobStatus status) {
    if (_isDisposed) return;
    _status = status;
    if (status.remainingCount > _songCount) {
      // The job waits for more songs than were counted (the first scan was still saving them):
      // count again, or the indicator shows a song count of 0.
      unawaited(_refreshCounts().then((_) => _publish()));
    }
    _publish();
    final waiting = status.waitingResultCount;
    final isFinishedOrStopped = status.activity != AnalysisJobActivity.running;
    if (waiting >= _batchToWaitFor || (waiting > 0 && isFinishedOrStopped)) {
      unawaited(_drain());
    }
  }

  /// A batch is never bigger than what is saved already: the first songs of a new library show at
  /// once, then two, four, eight more, up to [_batchSize].
  int get _batchToWaitFor => _savedCount.clamp(1, _batchSize);

  /// Saves one batch. Each saved batch changes the job's status, which calls this again while
  /// enough results wait.
  Future<void> _drain({bool isEverythingWanted = false}) async {
    if (!_mayTakeResults || _isDisposed) return;
    if (_isDraining) {
      _isDrainWanted = true;
      return;
    }
    _isDraining = true;
    try {
      do {
        _isDrainWanted = isEverythingWanted;
        _changedSinceTake.clear();
        var taken = await _service.takeResults(_batchSize);
        if (taken.isEmpty || _isDisposed) break;
        taken = await _withoutCutOffSongs(taken);
        final PhoneAnalysisWriteReport report;
        try {
          // No wait between this and the start of the write.
          taken = [
            for (final song in taken)
              if (!_changedSinceTake.contains(song.mediaStoreId)) song,
          ];
          final write = Future.sync(() => _writer.write(taken));
          _lastWrite = write.then<void>((_) {}, onError: (_) {});
          report = await write;
        } on Object catch (error, stack) {
          // Nothing was saved or confirmed: the results stay with the job and the next drain
          // tries them again.
          debugPrint('Analysis: could not save ${taken.length} songs: $error\n$stack');
          break;
        }
        await _service.confirmResults([for (final song in taken) song.mediaStoreId]);
        final notFinite = report.notFiniteMediaStoreIds;
        debugPrint(
          'Analysis: saved ${report.savedCount} of ${taken.length} songs'
          '${notFinite.isEmpty ? '' : '; NaN tags, analysing again: $notFinite'}',
        );
        await _requeue(notFinite);
        await _refreshCounts();
        _onResultsSaved(isSoundDataChanged: report.isSoundDataChanged);
        _publish();
      } while (_isDrainWanted && !_isDisposed);
    } finally {
      _isDraining = false;
    }
  }

  /// Drops the results of songs whose save was cut off: they are the cut-off file's.
  Future<List<PhoneAnalysis>> _withoutCutOffSongs(List<PhoneAnalysis> taken) async {
    final cutOffIds = await _cutOffSongIds();
    final dropped = [
      for (final song in taken)
        if (cutOffIds.contains(song.mediaStoreId)) song.mediaStoreId,
    ];
    if (dropped.isEmpty) return taken;
    await _service.confirmResults(dropped);
    return [
      for (final song in taken)
        if (!cutOffIds.contains(song.mediaStoreId)) song,
    ];
  }

  /// Songs whose results could not be saved get analysed again (they have no tags), if the
  /// user wants analysis now. The job reports a song whose tags still come out NaN as failed.
  Future<void> _requeue(List<int> mediaStoreIds) async {
    if (mediaStoreIds.isEmpty) return;
    await _serial(() async {
      if (_wish case AnalysisWish.now || AnalysisWish.onlyWhileCharging) {
        await _service.start(
          mediaStoreIds,
          onlyWhileCharging: _wish == AnalysisWish.onlyWhileCharging,
        );
      }
    });
  }

  Future<void> _refreshCounts() async {
    _songCount = await _presentSongCount();
    _savedCount = await _queries.presentAnalysedSongCount();
    _untaggedIds = (await _queries.presentMediaStoreIdsWithoutAnalysis()).toSet();
    // The job's notification counts like Home: "72 of 75 songs analysed" (R2-F10).
    if (_songCount != _sentSongCount && !_isDisposed) {
      _sentSongCount = _songCount;
      await _service.setLibrarySongCount(_songCount);
    }
  }

  void _publish() {
    if (_isDisposed) return;
    final failedIds = _status.failedIds.intersection(_untaggedIds);
    if (!setEquals(failedIds, _failedIds)) {
      _failedIds = failedIds;
      _failedChanges.add(failedIds);
    }
    final next = progressOf(
      status: _status,
      wish: _wish,
      songCount: _songCount,
      savedCount: _savedCount,
      failedCount: failedIds.length,
    );
    if (next == _current) return;
    _current = next;
    _progress.add(next);
  }

  /// Runs [work] after every earlier one. The caller gets its error; the next ones still run.
  Future<T> _serial<T>(Future<T> Function() work) {
    final run = _queue.then((_) => work());
    _queue = run.then<void>((_) {}, onError: (_) {});
    return run;
  }
}

/// The screens' view of the job. While a run goes on, every song not still waiting counts as
/// analysed (saved, waiting to be saved, or failed). When the job is idle, saved songs, waiting
/// results and failed songs count. Fill-ins (language, BPM/key, loudness or length for songs that
/// already have tags) never count as songs left: when only they are left, analysis shows as done (or
/// paused). [failedCount]: only the failed songs that are in the library and have no tags.
AnalysisProgress progressOf({
  required AnalysisJobStatus status,
  required AnalysisWish wish,
  required int songCount,
  required int savedCount,
  required int failedCount,
}) {
  int clamp(int count) => count.clamp(0, songCount);
  // Off: nothing runs, but Settings still needs to know if songs are left.
  if (wish == AnalysisWish.aiOff) {
    return _idleProgress(status, wish, songCount, savedCount, failedCount);
  }
  final duringRun = clamp(songCount - status.remainingCount);
  final isOnlyFillInsLeft = status.remainingCount == 0;
  return switch (status.activity) {
    AnalysisJobActivity.running || AnalysisJobActivity.waitingForCharging when isOnlyFillInsLeft =>
      _idleProgress(status, wish, songCount, savedCount, failedCount),
    AnalysisJobActivity.running => AnalysisProgress(
      activity: AnalysisActivity.running,
      analysedCount: duringRun,
      songCount: songCount,
      minutesLeft: status.minutesLeft,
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
    AnalysisJobActivity.idle => _idleProgress(status, wish, songCount, savedCount, failedCount),
  };
}

AnalysisProgress _idleProgress(
  AnalysisJobStatus status,
  AnalysisWish wish,
  int songCount,
  int savedCount,
  int failedCount,
) {
  final analysed = (savedCount + status.waitingFullResultCount + failedCount).clamp(0, songCount);
  final isLeftOver = wish == AnalysisWish.notNow && analysed < songCount;
  return AnalysisProgress(
    activity: isLeftOver ? AnalysisActivity.notRunning : AnalysisActivity.done,
    analysedCount: analysed,
    songCount: songCount,
  );
}
