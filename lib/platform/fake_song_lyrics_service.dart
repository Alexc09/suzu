import 'song_lyrics_service.dart';

/// A [SongLyricsService] for tests and screen work: lyrics come from [lyricsByMediaStoreId].
class FakeSongLyricsService implements SongLyricsService {
  FakeSongLyricsService({
    Map<int, SongLyricsFiles>? lyricsByMediaStoreId,
    this.canReadFiles = true,
    this.grantsAccess = true,
  }) : lyricsByMediaStoreId = lyricsByMediaStoreId ?? {};

  final Map<int, SongLyricsFiles> lyricsByMediaStoreId;
  bool canReadFiles;

  /// What [requestLyricsFilesAccess] answers.
  bool grantsAccess;

  /// Every song asked for, in order.
  final List<int> readCalls = [];

  @override
  Future<SongLyricsFiles> readLyrics({
    required int mediaStoreId,
    required String path,
  }) async {
    readCalls.add(mediaStoreId);
    final found = lyricsByMediaStoreId[mediaStoreId] ?? SongLyricsFiles.none;
    // Like the real reader: .lrc files are invisible without access.
    return canReadFiles
        ? found
        : SongLyricsFiles(
            embeddedText: found.embeddedText,
            embeddedTimedLines: found.embeddedTimedLines,
          );
  }

  @override
  Future<bool> canReadLyricsFiles() async => canReadFiles;

  @override
  Future<bool> requestLyricsFilesAccess() async {
    if (grantsAccess) canReadFiles = true;
    return grantsAccess;
  }
}
