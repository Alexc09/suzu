// The bridge between Flutter and the Kotlin playback and library code.
// Contract: docs/architecture.md › "The bridge contract".
// Regenerate with: dart run pigeon --input pigeons/bridge.dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/platform/bridge/bridge.g.dart',
    dartOptions: DartOptions(),
    kotlinOut:
        'android/app/src/main/kotlin/dev/musicplayer/music_player/bridge/Bridge.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'dev.musicplayer.music_player.bridge',
      errorClassName: 'BridgeError',
    ),
    dartPackageName: 'music_player',
  ),
)
/// A folder that holds audio, for the folder picker.
class MusicFolder {
  MusicFolder({
    required this.path,
    required this.relativePath,
    required this.songCount,
  });

  /// Absolute folder path, without a trailing slash,
  /// e.g. `/storage/emulated/0/Music/K-Pop`.
  String path;

  /// Path from the storage root, with a trailing slash, e.g. `Music/K-Pop/`.
  String relativePath;

  /// Songs directly in this folder (not in its subfolders).
  int songCount;
}

class SongRecord {
  SongRecord({
    required this.mediaStoreId,
    required this.path,
    required this.relativePath,
    required this.fileName,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArtist,
    required this.albumId,
    this.genre,
    this.trackNumber,
    this.year,
    required this.durationMs,
    required this.sizeBytes,
    required this.mimeType,
    required this.dateAddedSec,
    required this.dateModifiedSec,
  });

  int mediaStoreId;
  String path;
  String relativePath;
  String fileName;
  String title;
  String artist;
  String album;
  String albumArtist;
  int albumId;
  String? genre;
  int? trackNumber;
  int? year;
  int durationMs;
  int sizeBytes;
  String mimeType;
  int dateAddedSec;
  int dateModifiedSec;
}

class QueueItem {
  QueueItem({
    required this.songId,
    required this.mediaStoreId,
    required this.uri,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
  });

  /// Our database id.
  int songId;
  int mediaStoreId;

  /// content:// URI of the song.
  String uri;
  String title;
  String artist;
  String album;
  int durationMs;
}

enum RepeatMode { off, all, one }

class PlayerState {
  PlayerState({
    required this.isPlaying,
    required this.currentIndex,
    this.currentSongId,
    required this.positionMs,
    required this.durationMs,
    required this.bufferedMs,
    required this.repeatMode,
    required this.queueSongIds,
    this.errorMessage,
  });

  bool isPlaying;

  /// -1 when the queue is empty.
  int currentIndex;
  int? currentSongId;
  int positionMs;
  int durationMs;
  int bufferedMs;
  RepeatMode repeatMode;
  List<int> queueSongIds;
  String? errorMessage;
}

@HostApi()
abstract class LibraryHostApi {
  bool hasAudioPermission();

  @async
  bool requestAudioPermission();

  @async
  List<MusicFolder> listMusicFolders();

  @async
  List<SongRecord> scanSongs(List<String> folderPaths);

  @async
  Uint8List? loadArtwork(int mediaStoreId, int sizePx);
}

// Every player call is async because the Kotlin side first has to connect
// its MediaController to the playback service.
@HostApi()
abstract class PlayerHostApi {
  @async
  void setQueue(
    List<QueueItem> items,
    int startIndex,
    int startPositionMs,
    bool playWhenReady,
  );

  @async
  void play();

  @async
  void pause();

  @async
  void seekTo(int positionMs);

  @async
  void skipToNext();

  @async
  void skipToPrevious();

  @async
  void skipToIndex(int index);

  @async
  void insertNext(List<QueueItem> items);

  @async
  void append(List<QueueItem> items);

  @async
  void moveItem(int from, int to);

  @async
  void removeItem(int index);

  @async
  void setRepeatMode(RepeatMode mode);

  @async
  PlayerState getState();
}

@FlutterApi()
abstract class PlayerEvents {
  void onStateChanged(PlayerState state);

  void onSongCompleted(int songId, int playedMs);

  void onSongSkipped(int songId, int playedMs);
}
