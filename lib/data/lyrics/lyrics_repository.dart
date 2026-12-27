import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;

import '../../platform/song_lyrics_service.dart';
import 'lrc_parser.dart';
import 'lrclib_client.dart';
import 'lrclib_record.dart';
import 'lyric_shifts.dart';
import 'lyrics_cache.dart';
import 'lyrics_config.dart';
import 'lyrics_http.dart';
import 'lyrics_models.dart';
import 'lyrics_text_parser.dart';
import 'online_lyrics_result.dart';
import 'plain_lyrics_parser.dart';
import 'sylt_parser.dart';

/// Finds a song's lyrics. [lyricsFor] never uses the network; [findOnline] is the one explicit
/// online lookup, and it refuses unless the user turned online lookups on.
class LyricsRepository {
  LyricsRepository({
    required this._files,
    required this._cache,
    required this._lrclib,
    required this._isOnlineLookupOn,
    required this._shifts,
    this._gaps = const LyricsGapConfig(),
  });

  final SongLyricsService _files;
  final LyricsCache _cache;
  final LrclibClient _lrclib;
  final Future<bool> Function() _isOnlineLookupOn;
  final LyricShifts _shifts;
  final LyricsGapConfig _gaps;
  final StreamController<void> _savedChanges = StreamController<void>.broadcast(sync: true);

  /// Ticks after lyrics found online were saved, called wrong or brought back, so Search can read
  /// [storedLinesOf] again.
  Stream<void> get savedChanges => _savedChanges.stream;

  /// The song's lyrics from the phone, first found wins:
  /// 1. the `.lrc` file next to the song (LRC, or plain text when it has no times);
  /// 2. the song's tags: unsynced lyrics text read as LRC (some files keep LRC there), then
  ///    synced SYLT lyrics, then the unsynced text as plain text;
  /// 3. lyrics found online earlier and saved on the phone.
  /// Null when there are none. Timed lyrics of 1 and 2 fit a song whose start was cut ([LyricShifts]).
  Future<SongLyrics?> lyricsFor(LyricsTrack track) async {
    final files = await _files.readLyrics(mediaStoreId: track.mediaStoreId, path: track.path);
    final lrcFileText = files.lrcFileText;
    final embeddedText = files.embeddedText;
    final embeddedTimedLines = files.embeddedTimedLines;
    final fromPhone =
        (lrcFileText == null
            ? null
            : parseLyricsText(lrcFileText, source: LyricsSource.lrcFile, gaps: _gaps)) ??
        (embeddedText == null
            ? null
            : parseLrc(embeddedText, source: LyricsSource.embeddedTag, gaps: _gaps)) ??
        (embeddedTimedLines == null ? null : parseSylt(embeddedTimedLines, gaps: _gaps)) ??
        (embeddedText == null
            ? null
            : parsePlainLyrics(embeddedText, source: LyricsSource.embeddedTag));
    if (fromPhone is SyncedLyrics) return _shifts.fitted(track.songId, fromPhone, _gaps);
    if (fromPhone != null) return fromPhone;
    final saved = await _cache.read(track);
    return saved is OnlineLyricsFound ? saved.lyrics : null;
  }

  /// What an earlier online lookup left on the phone for [track] (found, or a remembered "not
  /// found"), without asking LRCLIB. Null when nothing is stored or it is out of date.
  Future<OnlineLyricsResult?> savedOnlineResult(LyricsTrack track) => _cache.read(track);

  /// Looks [track] up on LRCLIB ("Find lyrics online"). Word times are preferred, then line
  /// times, then plain text. Saved lyrics are answered from the
  /// phone; a remembered "not found" too, unless [bypassNotFound] ("Search again"). Found
  /// lyrics and "not found" are saved; network trouble is not. When the user turns online lookups
  /// off meanwhile, no further request goes out and the answer is [OnlineLyricsTurnedOff]. Lyrics
  /// that [refuse] took away are not found again.
  Future<OnlineLyricsResult> findOnline(LyricsTrack track, {bool bypassNotFound = false}) async {
    if (!await _isOnlineLookupOn()) return const OnlineLyricsTurnedOff();
    final saved = await _cache.read(track);
    if (saved is OnlineLyricsFound) return saved;
    if (saved is OnlineLyricsNotFound && !bypassNotFound) return saved;

    final lookup = await _lrclib.lookUp(
      track,
      isAllowed: _isOnlineLookupOn,
      refused: await _cache.refusedOf(track.songId),
    );
    // Brought back with Undo while the lookup ran.
    final broughtBack = await _cache.read(track);
    if (broughtBack is OnlineLyricsFound) return broughtBack;
    // Off since the last request went out: that it failed is no news any more.
    if (lookup is LrclibFailed && !await _isOnlineLookupOn()) return const OnlineLyricsTurnedOff();
    switch (lookup) {
      case LrclibFound(:final record, :final timesFit):
        for (final lrcText in [
          if (timesFit) ...[?record.wordSyncedLyrics, ?record.syncedLyrics],
        ]) {
          final synced = parseLrc(lrcText, source: LyricsSource.lrclib, gaps: _gaps);
          if (synced == null) continue;
          await _saveFound(track, record.id, lrcText, isSynced: true);
          return OnlineLyricsFound(synced);
        }
        final plainText = _plainText(record);
        final plain = plainText == null
            ? null
            : parsePlainLyrics(plainText, source: LyricsSource.lrclib);
        if (plain != null) {
          await _saveFound(track, record.id, plainText!, isSynced: false);
          return OnlineLyricsFound(plain);
        }
        await _unlessFull(() => _cache.saveNotFound(track, isInstrumental: false));
        return const OnlineLyricsNotFound();
      case LrclibNothing(:final isInstrumental):
        await _unlessFull(() => _cache.saveNotFound(track, isInstrumental: isInstrumental));
        return OnlineLyricsNotFound(isInstrumental: isInstrumental);
      case LrclibTurnedOff():
        return const OnlineLyricsTurnedOff();
      case LrclibFailed(failure: LyricsHttpFailure.noInternet):
        return const OnlineLyricsNoInternet();
      case LrclibFailed(failure: LyricsHttpFailure.unreachable, :final reason):
        return OnlineLyricsUnreachable(reason);
    }
  }

  /// "Wrong lyrics": takes the lyrics found online for [track] away, and [findOnline] passes them over
  /// from now on. Returns the Undo, or null when there were none.
  Future<Future<void> Function()?> refuse(LyricsTrack track) async {
    final undo = await _cache.refuse(track);
    _savedChanges.add(null);
    if (undo == null) return null;
    return () async {
      await undo();
      _savedChanges.add(null);
    };
  }

  Future<void> _saveFound(
    LyricsTrack track,
    int lrclibId,
    String text, {
    required bool isSynced,
  }) async {
    final isSaved = await _unlessFull(
      () => _cache.saveFound(track, lrclibId: lrclibId, text: text, isSynced: isSynced),
    );
    if (isSaved) _savedChanges.add(null);
  }

  /// An answer that can't be saved, as on a full phone, still counts: it is only asked for again
  /// next time. Returns whether it was saved.
  Future<bool> _unlessFull(Future<void> Function() save) async {
    try {
      await save();
      return true;
    } on FileSystemException catch (error) {
      debugPrint('Lyrics: the answer was not saved: $error');
      return false;
    }
  }

  /// The record's words without times. Some records have no plain lyrics, or LRC in them.
  String? _plainText(LrclibRecord record) {
    final plain = record.plainLyrics;
    SyncedLyrics? timed(String? text) =>
        text == null ? null : parseLrc(text, source: LyricsSource.lrclib, gaps: _gaps);
    final timedPlain = timed(plain);
    if (plain != null && plain.trim().isNotEmpty && timedPlain == null) return plain;
    final lines = (timedPlain ?? timed(record.syncedLyrics))?.lines;
    return lines?.map((line) => line.isGap ? '' : line.text).join('\n');
  }

  /// Every stored online lyrics line (song id, text, start) of [tracks], for Search. As [lyricsFor],
  /// it leaves out lyrics found for other tags than the song has now.
  Future<List<StoredLyricLine>> storedLinesOf(Iterable<LyricsTrack> tracks) =>
      _cache.storedLinesOf(tracks);
}
