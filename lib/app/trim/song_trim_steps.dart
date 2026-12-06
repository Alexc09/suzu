import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../features/player_bar/song_queue_items.dart';
import '../../features/trim_song/trim_song_seams.dart';
import '../../platform/player_service.dart';
import '../../platform/providers.dart';
import '../../platform/trim_service.dart';

/// The app's steps around Trim song ([TrimSongSeams]).
///
/// Before: the player lets go of the song if it is the current one, so it does not read the file
/// while it is replaced: it skips to the next song (playing on as it was), or pauses on the last.
///
/// After a saved trim:
/// - BPM/key and loudness are marked as not worked out yet (version 0), so the analysis job's
///   fill-in pass measures them again from the cut file (it follows the user's analysis setting).
///   Imported tags keep their BPM/key, as fill-ins never touch them; their loudness is measured.
/// - The song's row gets the new length, size and date at once, so lists and the queue show the
///   new length before the next scan (that row change also wakes the analysis job's queueing).
/// - If the player still holds the song as its current one (it was the last song), the queue is
///   set again at that song, paused at its start, so the player reads the new file.
class SongTrimSteps {
  SongTrimSteps(this._ref);

  final Ref _ref;

  PlayerService get _player => _ref.read(playerServiceProvider);

  Future<void> releaseSong(int songId) async {
    final state = await _player.getState();
    if (state.currentSongId != songId) return;
    if (state.currentIndex + 1 < state.queueSongIds.length) {
      await _player.skipToNext();
    } else {
      await _player.pause();
    }
  }

  Future<void> afterTrim(int songId, TrimOutcome outcome) async {
    final db = _ref.read(databaseProvider);
    await db.analysisQueries.updateAll({
      songId: const SongAnalysisCompanion(tempoKeyVersion: Value(0), loudnessVersion: Value(0)),
    });
    await _ref.read(libraryRepositoryProvider).updateSongRows({
      songId: SongsCompanion(
        durationMs: Value(outcome.durationMs),
        sizeBytes: outcome.sizeBytes > 0 ? Value(outcome.sizeBytes) : const Value.absent(),
        dateModifiedSec: outcome.dateModifiedSec > 0
            ? Value(outcome.dateModifiedSec)
            : const Value.absent(),
      ),
    });
    try {
      await _reloadIfCurrent(songId);
    } on Object catch (error) {
      // The file is saved; a queue that could not be set again only keeps the old length shown.
      debugPrint('Trim song: could not reload the player: $error');
    }
  }

  Future<void> _reloadIfCurrent(int songId) async {
    final state = await _player.getState();
    if (state.currentSongId != songId) return;
    final ids = state.queueSongIds;
    final songs = await _ref.read(libraryRepositoryProvider).songsByIds(ids.toSet());
    final ordered = songsInOrder(ids, songs);
    if (ordered.length != ids.length) return;
    await _player.setQueue(
      [for (final song in ordered) queueItemForSong(song)],
      startIndex: state.currentIndex,
      playWhenReady: false,
    );
  }
}

final songTrimStepsProvider = Provider<SongTrimSteps>(SongTrimSteps.new);

/// Fills in the trim page's seams.
Override trimSongSeamsOverride() => trimSongSeamsProvider.overrideWith((ref) {
  final steps = ref.read(songTrimStepsProvider);
  return TrimSongSeams(releaseSong: steps.releaseSong, afterTrim: steps.afterTrim);
});
