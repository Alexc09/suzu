import 'package:flutter/foundation.dart' show debugPrint;

import '../../platform/song_lyrics_service.dart';
import '../database/app_database.dart';
import '../queries/lyric_shift_queries.dart';
import 'lrc_parser.dart';
import 'lyrics_after_cut.dart';
import 'lyrics_config.dart';
import 'lyrics_models.dart';
import 'sylt_parser.dart';

/// Keeps the timed lyrics of a song (its `.lrc` file and tags) right after Trim song cut its start:
/// the files keep the uncut song's times, so the app remembers how much was cut. Lyrics found online
/// are looked up by the song's length, so they are never moved.
class LyricShifts {
  LyricShifts(this._db, this._files);

  final AppDatabase _db;
  final SongLyricsService _files;

  /// The keys ([lyricTimesKey]) of all timed lyrics the song has now, also of those that others hide:
  /// they show once the `.lrc` file is gone.
  Future<Set<String>> timesKeysOf({required int mediaStoreId, required String path}) async {
    final SongLyricsFiles files;
    try {
      files = await _files.readLyrics(mediaStoreId: mediaStoreId, path: path);
    } on Exception catch (error) {
      debugPrint('Lyrics: not read after a cut: $error'); // The trim itself is saved.
      return const {};
    }
    final timed = [
      if (files.lrcFileText case final text?) parseLrc(text, source: LyricsSource.lrcFile),
      if (files.embeddedText case final text?) parseLrc(text, source: LyricsSource.embeddedTag),
      if (files.embeddedTimedLines case final lines?) parseSylt(lines),
    ];
    return {
      for (final lyrics in timed)
        if (lyrics != null) lyricTimesKey(lyrics),
    };
  }

  /// Notes that [cutMs] were cut off the start of [song], whose file is cut already.
  Future<void> startWasCut(Song song, int cutMs) async => _db.addLyricShift(
    song.id,
    await timesKeysOf(mediaStoreId: song.mediaStoreId, path: song.path),
    cutMs,
  );

  /// [lyrics] of the song's file or tags, with the times the song has now.
  Future<SyncedLyrics> fitted(int songId, SyncedLyrics lyrics, LyricsGapConfig gaps) async =>
      lyricsAfterCut(lyrics, await _db.lyricShiftOf(songId, lyricTimesKey(lyrics)), gaps: gaps);
}
