import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/clock.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/providers.dart' hide clockProvider;
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/music_access.dart';
import 'package:music_player/platform/providers.dart';

import 'library_scan_service.dart';
import 'music_folder_choices.dart';
import 'music_places.dart';
import 'library_scan_state.dart';

final libraryScanServiceProvider = Provider<LibraryScanService>(
  (ref) => LibraryScanService(
    ref.watch(libraryServiceProvider),
    ref.watch(libraryRepositoryProvider),
    ref.watch(musicFolderChoicesProvider),
    ref.watch(musicPlacesProvider),
    () => ref.read(songRescueServiceProvider).findBroken(),
    ref.watch(unfinishedTrimsStoreProvider),
    (song, cutMs) => ref.read(lyricShiftsProvider).startWasCut(song, cutMs),
  ),
);

/// Gives these songs their new title, artist, album and length in the player's queue, if they are in
/// it. The app fills it in; without a player it does nothing.
final showNewFactsInQueueProvider = Provider<Future<void> Function(Set<int> songIds)>(
  (ref) => (_) async {},
);

/// The app-wide library scan: Settings › Rescan, the Music folders page, onboarding and the app
/// start all go through [LibraryScanViewModel.scan], so two scans never run at once.
final libraryScanProvider = NotifierProvider<LibraryScanViewModel, LibraryScanState>(
  LibraryScanViewModel.new,
);

class LibraryScanViewModel extends Notifier<LibraryScanState> {
  Future<void>? _runningScan;

  /// Whether a scan has looked through the folders since the app started. One without music access
  /// has not.
  bool get hasCheckedFolders => _hasCheckedFolders;
  bool _hasCheckedFolders = false;

  @override
  LibraryScanState build() {
    unawaited(_readSongCount());
    // Delete from phone, its Undo and tag edits change the library between scans; the count
    // shown with the last scan's result follows them (review round 3: Settings said "75 songs"
    // while the Library had 78).
    final changes = ref
        .read(libraryRepositoryProvider)
        .watchSongsChanged()
        .listen((_) => unawaited(_readSongCount()));
    ref.onDispose(changes.cancel);
    return const LibraryScanIdle();
  }

  /// Puts the library's present song count into the state, unless a scan is running (it reads
  /// the count itself when it ends).
  Future<void> _readSongCount() async {
    final count = await ref.read(libraryRepositoryProvider).presentSongCount();
    if (!ref.mounted || count == state.songCount) return;
    state = switch (state) {
      LibraryScanIdle() => LibraryScanIdle(songCount: count),
      LibraryScanFinished(:final outcome, :final finishedAt) => LibraryScanFinished(
        outcome: LibraryScanOutcome(report: outcome.report, songCount: count),
        finishedAt: finishedAt,
      ),
      LibraryScanAccessLost() => LibraryScanAccessLost(songCount: count),
      LibraryScanFailed(:final error) => LibraryScanFailed(error: error, songCount: count),
      LibraryScanRunning() => state,
    };
  }

  /// Scans the picked folders. A call while a scan runs joins that scan.
  Future<void> scan() => _runningScan ??= _scan().whenComplete(() => _runningScan = null);

  /// After the places, the ticked folders or a file changed. A scan that runs now may have read the
  /// old ones already, so another one follows it.
  Future<void> scanAfterChange() async {
    await _runningScan;
    await scan();
  }

  Future<void> _scan() async {
    final songCount = state.songCount;
    state = LibraryScanRunning(phase: LibraryScanPhase.findingSongs, songCount: songCount);
    try {
      final outcome = await ref
          .read(libraryScanServiceProvider)
          .scanPickedFolders(
            onPhase: (phase) {
              if (ref.mounted) {
                state = LibraryScanRunning(phase: phase, songCount: songCount);
              }
            },
          );
      if (outcome.hasChanges) ref.read(soundRepositoryProvider).invalidate();
      // Covers are kept by MediaStore id.
      final changedCovers = outcome.report.changedCoverMediaStoreIds;
      if (outcome.report.haveMediaStoreIdsMoved) {
        forgetCachedCovers(ref);
      } else if (changedCovers.isNotEmpty) {
        forgetCachedCovers(ref, mediaStoreIds: changedCovers);
      }
      if (changedCovers.isNotEmpty) await _showOutsideTheApp(changedCovers);
      if (!ref.mounted) return;
      final songsWithNewFacts = outcome.report.songIdsWithNewFacts;
      if (songsWithNewFacts.isNotEmpty) {
        // The scan is over without it: the player may take long to answer.
        unawaited(ref.read(showNewFactsInQueueProvider)(songsWithNewFacts));
      }
      _hasCheckedFolders = true;
      state = LibraryScanFinished(outcome: outcome, finishedAt: ref.read(clockProvider).now());
    } on AudioPermissionDeniedException {
      if (ref.mounted) state = LibraryScanAccessLost(songCount: songCount);
    } catch (error) {
      // Shown as "Couldn't check your music"; the cause stays in the state for logs and tests.
      if (ref.mounted) {
        _hasCheckedFolders = true;
        state = LibraryScanFailed(error: error, songCount: songCount);
      }
    }
  }

  /// The notification, the widgets and the car load these covers again. The library is up to date
  /// also when that fails.
  Future<void> _showOutsideTheApp(Set<int> mediaStoreIds) async {
    try {
      await ref.read(libraryServiceProvider).coversChanged(mediaStoreIds.toList());
    } on PlatformException catch (error) {
      debugPrint('Could not show the new covers outside the app: $error');
    }
  }

  /// "Turn it back on" ([turnOnMusicAccess]); rescans when access is on.
  /// Returns whether access is on now.
  Future<bool> turnAccessBackOn() async {
    final isGranted = await turnOnMusicAccess(ref);
    if (isGranted) await scan();
    return isGranted;
  }
}
