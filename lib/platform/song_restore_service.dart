import 'package:flutter/foundation.dart';

import 'full_backup_service.dart' show FullBackupLimits;

/// How large the parts of a picked backup may be, as anybody can have made it
/// (`SongRestoreLimitsData`).
@immutable
class SongRestoreLimits {
  const SongRestoreLimits({
    required this.zip,
    required this.maxMusicListBytes,
    required this.maxBackupBytes,
    required this.maxAnalysisBytes,
    required this.maxEmbeddingsBytes,
    required this.maxChordsBytes,
  });

  final FullBackupLimits zip;

  /// `music.json`, the list of songs.
  final int maxMusicListBytes;

  /// `backup.json`.
  final int maxBackupBytes;

  /// `analysis.json`.
  final int maxAnalysisBytes;

  /// `embeddings.bin`.
  final int maxEmbeddingsBytes;

  /// `chords.json`.
  final int maxChordsBytes;
}

/// What a restore would do with the songs of a backup now. [toAdd], [hereAlready], [inTheWay], [twins]
/// and [notRestorable] are all of them together.
@immutable
class SongRestoreCounts {
  const SongRestoreCounts({
    required this.toAdd,
    this.hereAlready = 0,
    this.inTheWay = 0,
    this.twins = 0,
    this.notRestorable = 0,
    this.toOtherFolder = 0,
    this.songBytes = 0,
    this.neededBytes = 0,
    this.freeBytes,
    this.hasRoom = true,
  });

  final int toAdd;
  final int hereAlready;

  /// Another file has the song's place and stays; the song is left out.
  final int inTheWay;

  /// Twice in the backup, byte for byte, for one place: written once.
  final int twins;

  /// Damaged, no songs, or not for this version.
  final int notRestorable;

  /// Of [toAdd]: they go below Music, as Android doesn't let the app write to their old folder.
  final int toOtherFolder;

  /// Of the songs to add.
  final int songBytes;

  /// With some spare room.
  final int neededBytes;

  /// Null when the phone doesn't say it.
  final int? freeBytes;
  final bool hasRoom;
}

/// What is in a picked file.
sealed class PickedBackupContent {
  const PickedBackupContent();
}

/// A backup with songs.
class PickedFullBackup extends PickedBackupContent {
  const PickedFullBackup({
    required this.smallZipPath,
    required this.counts,
    this.damagedFiles = const [],
    this.neverInBackup = 0,
  });

  /// A usual backup in the cache. The caller deletes it, unless [SongRestoreService.start] took it.
  final String smallZipPath;
  final SongRestoreCounts counts;

  /// Names of the app's own files that are damaged and so not in the small backup.
  final List<String> damagedFiles;

  /// Songs that could not be read when the backup was made.
  final int neverInBackup;
}

/// No backup with songs that can be used.
class PickedWithoutSongs extends PickedBackupContent {
  const PickedWithoutSongs(this.kind);
  final PickedWithoutSongsKind kind;
}

enum PickedWithoutSongsKind {
  /// A backup without songs: read it as always.
  small,
  noBackup,
  damaged,

  /// Made by a newer version of the app.
  newerVersion,

  /// A cloud app gives the file only from front to back, so its songs can't be reached. It can still
  /// be a [small] one.
  notSeekable,
}

/// The running restore of songs, or how the last one ended.
sealed class SongRestoreState {
  const SongRestoreState();
}

class SongRestoreRunning extends SongRestoreState {
  const SongRestoreRunning({
    required this.songCount,
    required this.songsDone,
    required this.percent,
  });

  /// The songs to add.
  final int songCount;
  final int songsDone;

  /// 0 to 100.
  final int percent;
}

/// Songs that are back stay in every case. Only after [SongRestoreSongsBack] do playlists wait.
sealed class SongRestoreEnd extends SongRestoreState {
  const SongRestoreEnd({this.addedSongs});

  /// Null when nobody could count them.
  final int? addedSongs;
}

/// Every song is through: here, or left out with its reason. Also when all were left out.
class SongRestoreSongsBack extends SongRestoreEnd {
  const SongRestoreSongsBack({super.addedSongs});
}

class SongRestoreNoRoom extends SongRestoreEnd {
  const SongRestoreNoRoom({super.addedSongs, required this.neededBytes, this.freeBytes});

  /// For the next song.
  final int neededBytes;
  final int? freeBytes;
}

/// The backup can't be read any more: a card taken out, or the app may no longer read the file.
class SongRestoreFileGone extends SongRestoreEnd {
  const SongRestoreFileGone({super.addedSongs});
}

/// The user stopped it, in the app or in the notification.
class SongRestoreStopped extends SongRestoreEnd {
  const SongRestoreStopped({super.addedSongs});
}

/// Android ended the work or the app.
class SongRestoreCutOff extends SongRestoreEnd {
  const SongRestoreCutOff({super.addedSongs});
}

/// Anything else; the reason is in Android's log.
class SongRestoreFailed extends SongRestoreEnd {
  const SongRestoreFailed({super.addedSongs});
}

/// The songs of a backup are back, its playlists are not restored yet.
@immutable
class UnfinishedRestore {
  const UnfinishedRestore({
    required this.id,
    required this.smallZipPath,
    required this.pieceCount,
    required this.added,
    required this.hereAlready,
    required this.leftOut,
  });

  final String id;

  /// A usual backup. Not to be deleted: see [SongRestoreService.forgetUnfinished].
  final String smallZipPath;

  /// Of [SongRestoreService.placedSongs].
  final int pieceCount;

  /// With [hereAlready] and [leftOut] all songs in the backup.
  final int added;
  final int hereAlready;
  final int leftOut;
}

/// Why a song of the backup is not on the phone.
enum SongLeftOutReason {
  /// Its bytes in the backup are not those that were saved.
  damaged,

  /// The file is no song.
  noSong,

  /// Its place or kind is one that this version of the app doesn't restore.
  notSupported,

  /// Another file has its place.
  inTheWay,

  /// Android did not take it.
  writeFailed,

  /// It could not be read when the backup was made. [LeftOutSong.fileInTheWay] is then the file at its
  /// old path, if there is one.
  neverInBackup,
}

/// What became of a song of the backup.
sealed class RestoredSong {
  const RestoredSong({required this.path});

  /// On the phone that made the backup, as in its list of songs.
  final String path;
}

/// On this phone at [pathHere], which can have another folder or file name than [path].
class PlacedSong extends RestoredSong {
  const PlacedSong({required super.path, required this.pathHere, required this.isNew});

  final String pathHere;

  /// This restore put it there.
  final bool isNew;
}

class LeftOutSong extends RestoredSong {
  const LeftOutSong({required super.path, required this.reason, this.fileInTheWay});

  final SongLeftOutReason reason;
  final String? fileInTheWay;
}

/// Android's side refused or failed. Nothing of the user's was changed.
class SongRestoreException implements Exception {
  const SongRestoreException(this.message, {this.isPhoneFull = false});

  /// Technical detail for logs, not for the screen.
  final String message;
  final bool isPhoneFull;

  @override
  String toString() => 'SongRestoreException: $message';
}

/// Brings the songs of a full backup back. The work goes on without the screen, and never at the same
/// time as a full backup. Every call can throw [SongRestoreException].
abstract interface class SongRestoreService {
  /// False on a platform that can't open full backups: every backup is then read as always.
  bool get isAvailable;

  /// False before Android 10: a full backup can be opened, and restored without its songs.
  Future<bool> canRestoreSongs();

  /// The address for [open] of [fileName] in the backup folder; null when it is not there.
  Future<String?> addressInFolder(String treeUri, String fileName);

  /// Looks into the backup at [address] and at the phone, and changes nothing. Can take seconds.
  Future<PickedBackupContent> open(String address, SongRestoreLimits limits);

  /// True: the file at [smallZipPath] was moved away and the restore runs; an end that nobody has seen
  /// is forgotten. False while a restore or a backup runs: the file is then still there.
  Future<bool> start({
    required String address,
    required String smallZipPath,
    required int songCount,
    required SongRestoreLimits limits,
  });

  /// The running restore, or how the last one ended, also in an earlier run of the app; null when
  /// there is nothing to tell. Every new listener gets the state now, then each change. The same state
  /// can come twice.
  Stream<SongRestoreState?> get states;

  /// Answers after the end was told.
  Future<void> stop();

  /// The user has seen the end. Nothing happens while a restore runs. An unfinished restore stays.
  Future<void> forgetEnd();

  /// Null when no playlists wait. Stays the same until [forgetUnfinished], or until a later restore
  /// brought all its songs back.
  Future<UnfinishedRestore?> unfinished();

  /// The songs of piece [index] of the unfinished restore [id], in the order of the backup.
  Future<List<RestoredSong>> placedSongs(String id, int index);

  /// Deletes the small backup and the list of songs of [id]. Nothing happens for another id.
  Future<void> forgetUnfinished(String id);
}

/// For the platforms that can't open full backups (yet).
class NoSongRestoreService implements SongRestoreService {
  const NoSongRestoreService();

  static const _notHere = SongRestoreException('This platform restores no songs');

  @override
  bool get isAvailable => false;

  @override
  Future<bool> canRestoreSongs() async => false;

  @override
  Future<String?> addressInFolder(String treeUri, String fileName) async => null;

  @override
  Future<PickedBackupContent> open(String address, SongRestoreLimits limits) async =>
      throw _notHere;

  @override
  Future<bool> start({
    required String address,
    required String smallZipPath,
    required int songCount,
    required SongRestoreLimits limits,
  }) async => throw _notHere;

  @override
  Stream<SongRestoreState?> get states => Stream.value(null);

  @override
  Future<void> stop() async {}

  @override
  Future<void> forgetEnd() async {}

  @override
  Future<UnfinishedRestore?> unfinished() async => null;

  @override
  Future<List<RestoredSong>> placedSongs(String id, int index) async => throw _notHere;

  @override
  Future<void> forgetUnfinished(String id) async {}
}
