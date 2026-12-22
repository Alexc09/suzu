// Converts between the Pigeon message classes and the platform value types.
import '../../core/shuffle/shuffle_choice.dart';
import '../models.dart';
import 'bridge.g.dart' as pg;

MusicFolder musicFolderFromBridge(pg.MusicFolder folder) => MusicFolder(
  path: folder.path,
  relativePath: folder.relativePath,
  songCount: folder.songCount,
);

SongRecord songRecordFromBridge(pg.SongRecord song) => SongRecord(
  mediaStoreId: song.mediaStoreId,
  path: song.path,
  relativePath: song.relativePath,
  fileName: song.fileName,
  title: song.title,
  artist: song.artist,
  album: song.album,
  albumArtist: song.albumArtist,
  albumId: song.albumId,
  genre: song.genre,
  trackNumber: song.trackNumber,
  year: song.year,
  durationMs: song.durationMs,
  hasNoLength: song.hasNoLength,
  sizeBytes: song.sizeBytes,
  mimeType: song.mimeType,
  dateAddedSec: song.dateAddedSec,
  dateModifiedSec: song.dateModifiedSec,
);

pg.QueueItem queueItemToBridge(QueueItem item) => pg.QueueItem(
  songId: item.songId,
  mediaStoreId: item.mediaStoreId,
  uri: item.uri,
  title: item.title,
  artist: item.artist,
  album: item.album,
  durationMs: item.durationMs,
);

PlayerState playerStateFromBridge(pg.PlayerState state) => PlayerState(
  isPlaying: state.isPlaying,
  currentIndex: state.currentIndex,
  currentSongId: state.currentSongId,
  positionMs: state.positionMs,
  positionAtUs: state.positionAtUs,
  durationMs: state.durationMs,
  bufferedMs: state.bufferedMs,
  repeatMode: repeatModeFromBridge(state.repeatMode),
  queueSongIds: List<int>.unmodifiable(state.queueSongIds),
  errorMessage: state.errorMessage,
);

FinishedPlay finishedPlayFromBridge(pg.FinishedPlay play) => FinishedPlay(
  playKey: play.playKey,
  songId: play.songId,
  startedAt: DateTime.fromMillisecondsSinceEpoch(play.startedAtMs),
  playedMs: play.playedMs,
  outcome: play.isCompleted
      ? SongPlayOutcome.completed
      : SongPlayOutcome.skipped,
);

OpenedFile openedFileFromBridge(pg.OpenedFile file) => OpenedFile(
  songId: file.songId,
  canOpen: file.canOpen,
  mediaStoreId: file.mediaStoreId,
  fileName: file.fileName,
  sizeBytes: file.sizeBytes,
  title: file.title,
  artist: file.artist,
  album: file.album,
  durationMs: file.durationMs,
);

RepeatMode repeatModeFromBridge(pg.RepeatMode mode) => switch (mode) {
  pg.RepeatMode.off => RepeatMode.off,
  pg.RepeatMode.all => RepeatMode.all,
  pg.RepeatMode.one => RepeatMode.one,
};

pg.ExtrasShuffle shuffleToBridge(ShuffleKind kind) => switch (kind) {
  ShuffleKind.off => pg.ExtrasShuffle.off,
  ShuffleKind.random => pg.ExtrasShuffle.random,
  ShuffleKind.similarity => pg.ExtrasShuffle.similarity,
};

pg.RepeatMode repeatModeToBridge(RepeatMode mode) => switch (mode) {
  RepeatMode.off => pg.RepeatMode.off,
  RepeatMode.all => pg.RepeatMode.all,
  RepeatMode.one => pg.RepeatMode.one,
};

ExportFolder exportFolderFromBridge(pg.ExportFolder folder) => ExportFolder(
  treeUri: folder.treeUri,
  storageRoot: folder.storageRoot,
  relativePath: folder.relativePath,
  label: folder.label,
);

/// [now]: when the service sent [timer].
SleepTimerState sleepTimerFromBridge(pg.SleepTimerData timer, DateTime now) => switch (timer.kind) {
  pg.SleepTimerKind.off => const SleepTimerOff(),
  pg.SleepTimerKind.afterMinutes => SleepTimerAfterMinutes(
    timer.minutes,
    endsAt: now.add(Duration(milliseconds: timer.remainingMs)),
  ),
  pg.SleepTimerKind.endOfSong => const SleepTimerEndOfSong(),
};

pg.TextFile textFileToBridge(TextFile file) =>
    pg.TextFile(fileName: file.fileName, utf8Text: file.utf8Text);
