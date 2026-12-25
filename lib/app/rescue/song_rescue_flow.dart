import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/analysis/analysis_running.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../features/library_scan/library_scan_state.dart';
import '../../features/library_scan/library_scan_view_model.dart';
import '../../platform/providers.dart';
import '../../platform/song_rescue_service.dart';
import '../wiring/app_navigation.dart';
import '../wiring/playing_file_release.dart';
import 'song_rescue_sheets.dart';

/// Songs that were cut off because the app closed while a trim or a tag save wrote them: asks to
/// put the old file back, once at the app's start (or when music access is back) and before the song is trimmed or edited again.
class SongRescueFlow {
  SongRescueFlow(this._ref);

  final Ref _ref;

  /// Asks about each broken song, one after the other.
  Future<void> askAtStart() async {
    for (final song in await _findBroken()) {
      await _ask(song, await _rowOf(song));
    }
  }

  /// Asks about the broken ones of [songIds]. False when every one of [songIds] is still broken.
  Future<bool> askBefore(List<int> songIds) async {
    var brokenCount = 0;
    for (final song in await _findBroken()) {
      final row = await _rowOf(song);
      if (row == null || !songIds.contains(row.id)) continue;
      if (!await _ask(song, row)) brokenCount++;
    }
    return brokenCount < songIds.length;
  }

  Future<List<BrokenSong>> _findBroken() async {
    try {
      return await _ref.read(songRescueServiceProvider).findBroken();
    } on Exception catch (error) {
      // Never in the way of the app; Kotlin refuses to write a broken song, and the next start
      // looks again.
      debugPrint('Could not look for broken songs: $error');
      return const [];
    }
  }

  Future<Song?> _rowOf(BrokenSong song) async {
    final db = _ref.read(databaseProvider);
    // By path: Android may have given the noted id to another song since.
    final query = db.select(db.songs)..where((row) => row.path.equals(song.path));
    final rows = await query.get();
    return rows.where((row) => !row.isMissing).firstOrNull ?? rows.firstOrNull;
  }

  /// True when the song is whole again.
  Future<bool> _ask(BrokenSong song, Song? row) async {
    final context = _ref.read(rootNavigatorKeyProvider).currentContext;
    if (context == null || !context.mounted) return false;
    final title = row?.title ?? song.fileName;
    final result = await showAppBottomSheet<SongPutBackResult>(
      context: context,
      builder: (_) => SongRescueSheet(title: title, onPutBack: () => _putBack(song, row)),
    );
    if (result == null || !context.mounted) return false;
    if (result.outcome == SongPutBackOutcome.putBack) {
      final l10n = AppLocalizations.of(context);
      final otherFilePath = result.otherFilePath;
      showAppSnackBar(
        context,
        message: otherFilePath == null
            ? l10n.songRescueDone(title)
            : l10n.songRescueDoneOtherFile(title, otherFilePath),
      );
      return true;
    }
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => SongRescueFailedSheet(title: title, result: result),
    );
    return false;
  }

  Future<SongPutBackResult> _putBack(BrokenSong song, Song? row) async {
    final songIds = {?row?.id};
    final result = await _ref
        .read(libraryRepositoryProvider)
        .oneAtATime(() => _write(song, row, songIds));
    // Settled: the song is whole, or its old file is saved elsewhere and the cut-off one stays.
    final isPutBack = result.outcome == SongPutBackOutcome.putBack;
    if (isPutBack || result.rescuedPath != null) {
      unawaited(_readAgain(songIds, isPutBack: isPutBack));
    }
    return result;
  }

  /// Not next to a scan, which would list the file while it changes.
  Future<SongPutBackResult> _write(BrokenSong song, Song? row, Set<int> songIds) async {
    final files = _ref.read(playingFileReleaseProvider);
    Future<void> Function()? goBack;
    final SongPutBackResult result;
    try {
      result = await _ref
          .read(songRescueServiceProvider)
          .putBack(song.mediaStoreId, beforeWrite: () async => goBack = await files.leave(songIds));
    } on Exception catch (error) {
      debugPrint('Could not put a song back: $error');
      await _tryAfterWrite(() async => goBack?.call());
      return (outcome: SongPutBackOutcome.failed, rescuedPath: null, otherFilePath: null);
    }
    await _tryAfterWrite(
      () async => result.outcome == SongPutBackOutcome.putBack
          ? await _ref
                .read(analysisControlsProvider)
                .songFilesChanged(
                  {song.mediaStoreId, ?row?.mediaStoreId}.toList(),
                  isSoundSame: false,
                )
          : await goBack?.call(),
    );
    return result;
  }

  /// What the file is now is certain by then: a failure here must not hide it.
  Future<void> _tryAfterWrite(Future<void> Function() work) async {
    try {
      await work();
    } on Exception catch (error) {
      debugPrint('After putting a song back: $error');
    }
  }

  /// The library follows the file as it is now, and the player reads a song that was put back again.
  Future<void> _readAgain(Set<int> songIds, {required bool isPutBack}) async {
    await _ref.read(libraryScanProvider.notifier).scanAfterChange();
    await _ref.read(analysisControlsProvider).queueSongs();
    if (isPutBack) await _ref.read(playingFileReleaseProvider).reload(songIds);
  }
}

final songRescueFlowProvider = Provider<SongRescueFlow>(SongRescueFlow.new);

/// Asks when music access is back while the app runs: without it nobody could see at the start that
/// a song is cut off. Read once by the main shell.
final songRescueAfterAccessProvider = Provider<void>((ref) {
  var wasLost = false;
  ref.listen(libraryScanProvider, (_, state) {
    if (state is LibraryScanAccessLost) wasLost = true;
    if (state is! LibraryScanFinished || !wasLost) return;
    wasLost = false;
    unawaited(ref.read(songRescueFlowProvider).askAtStart());
  }, fireImmediately: true);
});
