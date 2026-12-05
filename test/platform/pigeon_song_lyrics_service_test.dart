import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/pigeon_song_lyrics_service.dart';
import 'package:music_player/platform/song_lyrics_service.dart';

/// Host API that answers like Kotlin's LyricsBridge.
class _RecordingLyricsHostApi extends pg.LyricsHostApi {
  pg.SongLyricsFound found = pg.SongLyricsFound();
  bool canRead = false;
  Object pickAnswer = true;
  final List<(int, String)> readCalls = [];

  @override
  Future<pg.SongLyricsFound> readLyrics(int mediaStoreId, String path) async {
    readCalls.add((mediaStoreId, path));
    return found;
  }

  @override
  Future<bool> canReadLyricsFiles() async => canRead;

  @override
  Future<bool> requestLyricsFilesAccess() async {
    final answer = pickAnswer;
    if (answer is Exception) throw answer;
    return answer as bool;
  }
}

void main() {
  test('passes the song through and maps every lyrics source', () async {
    final host = _RecordingLyricsHostApi()
      ..found = pg.SongLyricsFound(
        lrcFileText: '[00:01.00]made up',
        embeddedText: 'made up words',
        embeddedTimedLines: [
          pg.LyricsTimedLine(startMs: 500, text: 'made up one'),
          pg.LyricsTimedLine(startMs: 2000, text: '\nmade up two'),
        ],
      );
    final lyrics = await PigeonSongLyricsService(hostApi: host).readLyrics(
      mediaStoreId: 42,
      path: '/storage/emulated/0/Music/Made Up/song.mp3',
    );
    expect(host.readCalls, [
      (42, '/storage/emulated/0/Music/Made Up/song.mp3'),
    ]);
    expect(lyrics.lrcFileText, '[00:01.00]made up');
    expect(lyrics.embeddedText, 'made up words');
    expect(lyrics.embeddedTimedLines, const [
      TimedLyricText(startMs: 500, text: 'made up one'),
      TimedLyricText(startMs: 2000, text: '\nmade up two'),
    ]);
  });

  test('a song with nothing found is empty', () async {
    final lyrics = await PigeonSongLyricsService(
      hostApi: _RecordingLyricsHostApi(),
    ).readLyrics(mediaStoreId: 1, path: '/storage/emulated/0/a.mp3');
    expect(lyrics.isEmpty, isTrue);
    expect(lyrics.embeddedTimedLines, isNull);
  });

  test('asks the bridge about and for file access', () async {
    final host = _RecordingLyricsHostApi();
    final service = PigeonSongLyricsService(hostApi: host);
    expect(await service.canReadLyricsFiles(), isFalse);
    host.canRead = true;
    expect(await service.canReadLyricsFiles(), isTrue);
    host.pickAnswer = false;
    expect(await service.requestLyricsFilesAccess(), isFalse);
    host.pickAnswer = true;
    expect(await service.requestLyricsFilesAccess(), isTrue);
  });

  test('a busy folder picker becomes a StateError', () async {
    final host = _RecordingLyricsHostApi()
      ..pickAnswer = PlatformException(code: 'picker-busy');
    await expectLater(
      PigeonSongLyricsService(hostApi: host).requestLyricsFilesAccess(),
      throwsStateError,
    );
  });
}
