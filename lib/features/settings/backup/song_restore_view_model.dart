import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/backup/backup_document.dart';
import '../../../data/backup/song_restore_result.dart';
import '../../../data/backup/song_restores.dart';
import '../../../platform/music_access.dart';
import '../../../platform/providers.dart';
import '../../../platform/song_restore_service.dart';
import 'backup_wiring.dart';
import 'song_restore_stage.dart';
import 'song_restore_wiring.dart';

/// Restores a backup with songs step by step. Lives as long as the app, so the restore goes on, and its
/// end is known, on every page. Null: nothing runs and nothing is to be told.
///
/// Each restore is told once: in the open sheet, by the Restore page while it shows, or by a message
/// on other pages (lib/app). Whoever tells it calls [claim] first.
class SongRestoreViewModel extends Notifier<SongRestoreStage?> {
  /// The restore was started in this run of the app: its playlists follow without another question.
  bool _isStartedHere = false;
  String? _fileName;

  /// What Android's side told last.
  SongRestoreState? _job;
  Future<void>? _looking;

  SongRestoreStage? _told;
  final Set<String> _toldWaiting = {};

  /// Set by whoever opens the sheet.
  bool isSheetOpen = false;

  /// Set by the Restore page, which opens the sheet itself.
  bool isRestorePageOnShow = false;

  /// For those that don't watch it.
  SongRestoreStage? get stage => ref.mounted ? state : null;

  SongRestores get _restores => ref.read(songRestoresProvider);

  @override
  SongRestoreStage? build() {
    if (ref.watch(songRestoreServiceProvider).isAvailable) {
      final states = ref
          .watch(songRestoresProvider)
          .states
          .listen(
            _follow,
            onError: (Object error) => debugPrint('The state of the restore is unknown: $error'),
          );
      ref.onDispose(states.cancel);
    }
    return null;
  }

  void _follow(SongRestoreState? job) {
    final before = _job;
    _job = job;
    switch (job) {
      case null:
        if (state == null) unawaited(lookForWaiting());
      case SongRestoreRunning():
        final now = state;
        state = BringingSongsBack(
          job,
          isStopping: before is SongRestoreRunning && now is BringingSongsBack && now.isStopping,
        );
      case SongRestoreEnd() when job.runtimeType == before.runtimeType:
        break; // The same end, told twice.
      case SongRestoreSongsBack():
        unawaited(_isStartedHere ? finish() : lookForWaiting(isAfterSongsBack: true));
      case SongRestoreEnd():
        _isStartedHere = false;
        _fileName = null;
        state = SongsNotAllBack(job);
        // The songs that are back stay, and no playlists follow, which would look for them.
        if (job.addedSongs != 0) unawaited(ref.read(restoreLibraryProvider).scan());
    }
  }

  /// Whether playlists wait for their songs, or for the user's answer.
  Future<void> lookForWaiting({bool isAfterSongsBack = false}) =>
      _looking ??= _lookForWaiting(isAfterSongsBack).whenComplete(() => _looking = null);

  Future<void> _lookForWaiting(bool isAfterSongsBack) async {
    if (!ref.read(songRestoreServiceProvider).isAvailable) return;
    bool isTaken() => state != null && !(isAfterSongsBack && state is BringingSongsBack);
    if (isTaken()) return;
    final UnfinishedRestore? waiting;
    BackupDocument? document;
    try {
      waiting = await _restores.unfinished();
      if (waiting != null) document = await _read(waiting.smallZipPath);
    } on Exception catch (error) {
      debugPrint('Could not ask for playlists that wait: $error');
      if (ref.mounted && state is BringingSongsBack && isAfterSongsBack) state = null;
      return;
    }
    if (!ref.mounted || isTaken()) return;
    state = switch (waiting) {
      final waiting? => PlaylistsWait(waiting.id, document: document),
      null => isAfterSongsBack ? const AllRestoredEarlier() : null,
    };
  }

  Future<BackupDocument?> _read(String path) async {
    try {
      return await ref.read(backupServiceProvider).readFile(path);
    } on Exception catch (error) {
      debugPrint('The backup whose playlists wait can not be read: $error');
      return null;
    }
  }

  /// False when it did not start: something else runs. Throws [SongRestoreException].
  Future<bool> start(PickedRestoreWithSongs picked, {required String fileName}) async {
    final before = state;
    if (before?.isBusy ?? false) return false;
    _isStartedHere = true;
    _fileName = fileName;
    // At once, not when Android's side tells it: an older question must not show meanwhile.
    final starting = state = BringingSongsBack(
      SongRestoreRunning(songCount: picked.content.counts.toAdd, songsDone: 0, percent: 0),
    );
    var isStarted = false;
    try {
      return isStarted = await _restores.start(picked);
    } finally {
      if (!isStarted && ref.mounted) {
        _isStartedHere = false;
        if (identical(state, starting)) state = before;
      }
    }
  }

  Future<void> stop() async {
    final now = state;
    if (now is! BringingSongsBack || now.isStopping) return;
    state = BringingSongsBack(now.progress, isStopping: true);
    try {
      await _restores.stop();
    } on Exception catch (error) {
      debugPrint('Could not stop the restore: $error');
      if (!ref.mounted) return;
      if (state case BringingSongsBack(:final progress)) state = BringingSongsBack(progress);
    }
  }

  /// Restores the playlists and the rest of the user's data. [without]: the user goes on without
  /// these songs.
  Future<void> finish({RestoreMissesSongs? without}) async {
    if (state is RestoringPlaylists) return;
    _isStartedHere = false;
    state = const RestoringPlaylists();
    final finished = await _restores.finish(without: without);
    if (!ref.mounted) return;
    state = switch (finished) {
      RestoreDone(:final result) => AllRestored(result, fileName: _fileName),
      final RestoreMissesSongs missing => RestoredSongsNotFound(missing),
      RestoreNotFinished(reason: RestoreNotFinishedReason.songsStillComing) => switch (_job) {
        final SongRestoreRunning running => BringingSongsBack(running),
        _ => null,
      },
      RestoreNotFinished(:final reason) => PlaylistsNotRestored(reason),
      NothingToFinish() => null,
    };
  }

  Future<bool> allowAccess() => turnOnMusicAccess(ref);

  /// Asks for music access, then goes on.
  Future<void> allowAccessAndFinish() async {
    if (await allowAccess()) await finish();
  }

  /// "Not now": final, so only for that button. Throws when it could not be saved.
  Future<bool> dismiss(PlaylistsWait waiting) async {
    final isGone = await _restores.dismissUnfinished(waiting.id);
    if (isGone && ref.mounted && identical(state, waiting)) {
      state = null;
      await _forgetEnd();
    }
    return isGone;
  }

  Future<void> undo(SongRestoreResult result) => _restores.undo(result);

  bool wasTold(SongRestoreStage stage) =>
      identical(stage, _told) || stage is PlaylistsWait && _toldWaiting.contains(stage.id);

  void claim(SongRestoreStage stage) {
    _told = stage;
    if (stage is PlaylistsWait) _toldWaiting.add(stage.id);
  }

  /// The state came while the open sheet showed another backup, so nobody has told it yet.
  Future<void> tellAfterSheet() async {
    // The Restore page knows only in the next frame that it shows again; it comes before a message.
    await WidgetsBinding.instance.endOfFrame;
    if (ref.mounted && !isSheetOpen) ref.notifyListeners();
  }

  /// The user has seen [stage] and closed it. Playlists that wait still wait, but are only told again
  /// when the Restore page opens or the app starts.
  Future<void> seen(SongRestoreStage stage) async {
    if (!ref.mounted || !identical(state, stage) || stage.isBusy) return;
    if (stage is PlaylistsWait) return _forgetEnd();
    try {
      // First, so that nobody tells it a second time.
      if (await _restores.unfinished() case final waiting?) _toldWaiting.add(waiting.id);
    } on Exception catch (error) {
      debugPrint('Could not ask for playlists that wait: $error');
    }
    if (!ref.mounted || !identical(state, stage)) return;
    state = null;
    await _forgetEnd();
    await lookForWaiting();
  }

  /// Else Android's side tells the end again at the next start.
  Future<void> _forgetEnd() async {
    try {
      await _restores.forgetEnd();
    } on Exception catch (error) {
      debugPrint('Could not forget the end of the restore: $error');
    }
  }
}

final songRestoreViewModelProvider = NotifierProvider<SongRestoreViewModel, SongRestoreStage?>(
  SongRestoreViewModel.new,
);
