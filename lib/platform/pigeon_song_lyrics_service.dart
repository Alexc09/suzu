import 'package:flutter/services.dart';

import 'bridge/bridge.g.dart' as pg;
import 'pigeon_system_service.dart';
import 'song_lyrics_service.dart';

/// [SongLyricsService] backed by the Kotlin LyricsBridge.
class PigeonSongLyricsService implements SongLyricsService {
  PigeonSongLyricsService({pg.LyricsHostApi? hostApi})
    : _hostApi = hostApi ?? pg.LyricsHostApi();

  final pg.LyricsHostApi _hostApi;

  @override
  Future<SongLyricsFiles> readLyrics({
    required int mediaStoreId,
    required String path,
  }) async {
    final found = await _hostApi.readLyrics(mediaStoreId, path);
    final timedLines = found.embeddedTimedLines;
    return SongLyricsFiles(
      lrcFileText: found.lrcFileText,
      embeddedText: found.embeddedText,
      embeddedTimedLines: timedLines == null
          ? null
          : List.unmodifiable(
              timedLines.map(
                (line) =>
                    TimedLyricText(startMs: line.startMs, text: line.text),
              ),
            ),
    );
  }

  @override
  Future<bool> canReadLyricsFiles() => _hostApi.canReadLyricsFiles();

  @override
  Future<bool> requestLyricsFilesAccess() async {
    try {
      return await _hostApi.requestLyricsFilesAccess();
    } on PlatformException catch (error) {
      if (error.code == PigeonSystemService.pickerBusyCode) {
        throw StateError('The folder picker is already showing');
      }
      rethrow;
    }
  }
}
