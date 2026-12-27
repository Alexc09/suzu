import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../data/analysis/analysis_running.dart';
import '../../data/database/app_database.dart';
import '../../data/logic/guessed_length.dart';
import '../../data/lyrics/lyrics_providers.dart';
import '../../data/providers.dart';
import '../../data/queries/analysis_queries.dart';
import '../../data/queries/lyric_shift_queries.dart';
import '../../features/trim_song/trim_song_seams.dart';
import '../../platform/trim_service.dart';
import '../wiring/playing_file_release.dart';
import '../wiring/song_loudness_sync.dart';

/// The app's steps around Trim song ([TrimSongSeams]).
///
/// Right before the file changes: the player lets go of the song ([PlayingFileRelease]), and goes
/// back to it when the write fails.
///
/// After a saved trim:
/// - The analysis job forgets what it found in the uncut file, also a result not saved yet.
/// - BPM/key and loudness are marked as not worked out yet (version 0), so the analysis job's
///   fill-in pass measures them again from the cut file (it follows the user's analysis setting).
///   Imported tags keep their BPM/key, as fill-ins never touch them; their loudness is measured.
/// - The old loudness goes, also from the player, before it reads the new file: it was the whole
///   song's, and with the analysis off nothing would ever correct it.
/// - The saved chords go: their times are the uncut song's.
/// - A cut at the start is noted for the timed lyrics in the song's `.lrc` file and tags, which keep the
///   uncut song's times ([LyricShifts]).
/// - The song's row gets the new length, size and date at once, so lists and the queue show the
///   new length before the next scan (that row change also wakes the analysis job's queueing).
/// - A player still on the song reads the new file.
class SongTrimSteps {
  SongTrimSteps(this._ref);

  final Ref _ref;

  Future<Future<void> Function()> releaseSong(int songId) =>
      _ref.read(playingFileReleaseProvider).leave({songId});

  Future<void> afterTrim(int songId, TrimOutcome outcome) async {
    final db = _ref.read(databaseProvider);
    final songs = await _ref.read(libraryRepositoryProvider).songsByIds([songId]);
    await _ref.read(analysisControlsProvider).songFilesChanged([
      for (final song in songs) song.mediaStoreId,
    ], isSoundSame: false);
    await db.analysisQueries.updateAll({songId: trimmedSongAnalysis});
    await _ref.read(songLoudnessSyncProvider).send();
    final lyricKeys = outcome.cutStartMs > 0 && songs.isNotEmpty
        ? await _ref
              .read(lyricShiftsProvider)
              .timesKeysOf(mediaStoreId: songs.single.mediaStoreId, path: songs.single.path)
        : const <String>{};
    // Together: the lyrics page reads again when the row changes, and the run over all songs looks again when the row changes, and must not find the old
    // chords then.
    await db.transaction(() async {
      await db.chordQueries.deleteOf(songId);
      if (outcome.cutStartMs > 0) {
        await db.addLyricShift(songId, lyricKeys, outcome.cutStartMs);
      }
      await _ref.read(libraryRepositoryProvider).updateSongRows({
        songId: SongsCompanion(
          durationMs: Value(outcome.durationMs),
          guessedDurationMs: Value(
            guessedLengthOf(androidMs: outcome.androidDurationMs, decodedMs: outcome.durationMs),
          ),
          sizeBytes: outcome.sizeBytes > 0 ? Value(outcome.sizeBytes) : const Value.absent(),
          dateModifiedSec: outcome.dateModifiedSec > 0
              ? Value(outcome.dateModifiedSec)
              : const Value.absent(),
        ),
      });
    });
    await _ref.read(playingFileReleaseProvider).reload({songId});
  }
}

final songTrimStepsProvider = Provider<SongTrimSteps>(SongTrimSteps.new);

/// Fills in the trim page's seams.
Override trimSongSeamsOverride() => trimSongSeamsProvider.overrideWith((ref) {
  final steps = ref.read(songTrimStepsProvider);
  return TrimSongSeams(releaseSong: steps.releaseSong, afterTrim: steps.afterTrim);
});
