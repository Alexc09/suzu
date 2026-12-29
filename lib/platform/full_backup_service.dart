import 'package:flutter/foundation.dart';

import 'models/export_folder.dart';

/// A song for a full backup.
@immutable
class FullBackupSong {
  const FullBackupSong({
    required this.mediaStoreId,
    required this.path,
    required this.title,
    this.isMissing = false,
  });

  final int mediaStoreId;
  final String path;

  /// To name the song if it can't be read.
  final String title;

  /// The last scan did not find it. Named as left out only when its card is out; a deleted song is not.
  final bool isMissing;
}

/// How large a full backup may be in ways other than bytes (`FullBackupLimitsData`).
@immutable
class FullBackupLimits {
  const FullBackupLimits({
    required this.maxFiles,
    required this.maxListBytes,
    required this.maxNamePartBytes,
    required this.maxNameParts,
  });

  /// Files in the zip.
  final int maxFiles;

  /// The zip's list of files.
  final int maxListBytes;

  /// The name of one file or folder.
  final int maxNamePartBytes;

  /// Folders above each other, with the file itself.
  final int maxNameParts;
}

/// What a full backup is made of, and where it goes.
@immutable
class FullBackupRequest {
  const FullBackupRequest({
    required this.smallZipPath,
    required this.treeUri,
    required this.songs,
    required this.songBytes,
    required this.limits,
    required this.maxMusicListBytes,
  });

  /// The usual backup, in the app's own storage.
  final String smallZipPath;

  /// The folder the user picked.
  final String treeUri;
  final List<FullBackupSong> songs;

  /// All songs that are not missing together, as the library knows it.
  final int songBytes;
  final FullBackupLimits limits;

  /// The list of songs: no restore reads a larger one.
  final int maxMusicListBytes;
}

/// A song that is not in the backup.
@immutable
class FullBackupLeftOut {
  const FullBackupLeftOut({required this.path, required this.title, required this.reason});

  final String path;
  final String title;

  /// Android's own words in English: for logs, not for the screen.
  final String reason;
}

/// The running full backup, or how the last one ended.
sealed class FullBackupState {
  const FullBackupState({required this.folder});

  /// Null only for a [FullBackupCutOff] of which no more is known.
  final ExportFolder? folder;
}

class FullBackupRunning extends FullBackupState {
  const FullBackupRunning({
    required super.folder,
    required this.songCount,
    required this.songsDone,
    required this.percent,
    this.isPreparing = false,
  });

  /// All songs that were asked for.
  final int songCount;
  final int songsDone;

  /// 0 to 100. Stays at 100 for a while, when the finished file is checked.
  final int percent;

  /// Nothing is copied yet: the songs and the room for them are looked at. No progress to show.
  final bool isPreparing;
}

/// Only after [FullBackupSaved] is there a new file in the folder.
sealed class FullBackupEnd extends FullBackupState {
  const FullBackupEnd({required super.folder});
}

/// The backup is whole, checked and in the folder.
class FullBackupSaved extends FullBackupEnd {
  const FullBackupSaved({
    required super.folder,
    required this.fileName,
    required this.songCount,
    required this.sizeBytes,
    this.leftOut = const [],
  });

  final String fileName;

  /// Songs in the backup.
  final int songCount;
  final int sizeBytes;
  final List<FullBackupLeftOut> leftOut;
}

class FullBackupNoRoom extends FullBackupEnd {
  const FullBackupNoRoom({required super.folder, required this.neededBytes, this.freeBytes});

  final int neededBytes;

  /// Null when the storage does not say it.
  final int? freeBytes;
}

/// The card holds no file as large as this one (4 GB or more).
class FullBackupCardLimit extends FullBackupEnd {
  const FullBackupCardLimit({required super.folder, required this.neededBytes});

  final int neededBytes;
}

/// The folder is gone, the app may no longer use it, or it can't rename files.
class FullBackupFolderGone extends FullBackupEnd {
  const FullBackupFolderGone({required super.folder});
}

/// Not one song could be read.
class FullBackupNoSongReadable extends FullBackupEnd {
  const FullBackupNoSongReadable({required super.folder, required this.leftOut});

  final List<FullBackupLeftOut> leftOut;
}

/// The user stopped it, in the app or in the notification.
class FullBackupStopped extends FullBackupEnd {
  const FullBackupStopped({required super.folder});
}

/// Android ended the work or the app.
class FullBackupCutOff extends FullBackupEnd {
  const FullBackupCutOff({required super.folder, this.fileName});

  /// The name the file was to get, if it is known.
  final String? fileName;
}

/// Anything else; the reason is in Android's log.
class FullBackupFailed extends FullBackupEnd {
  const FullBackupFailed({required super.folder});
}

/// A full backup could not be started. The small zip may still be there.
class FullBackupException implements Exception {
  const FullBackupException(this.message);

  /// Technical detail for logs, not for the screen.
  final String message;

  @override
  String toString() => 'FullBackupException: $message';
}

/// Backups with all songs in them. The work goes on without the screen, one backup at a time.
abstract interface class FullBackupService {
  /// False on a platform that can't make them: then no way in shows.
  bool get isAvailable;

  /// The running backup, or how the last one ended, also in an earlier run of the app; null when
  /// there is nothing to tell. Every new listener gets the state now, then each change. The same state
  /// can come twice.
  Stream<FullBackupState?> get states;

  /// True: the file at `smallZipPath` was taken over and the backup runs; an end that nobody has seen
  /// is forgotten. False while another one runs: the file is then still there. Throws
  /// [FullBackupException] when the folder is no picked one or the file can't be taken over.
  Future<bool> start(FullBackupRequest request);

  /// Answers after the end was told. That is still [FullBackupSaved] when the file was already whole.
  Future<void> stop();

  /// The user has seen the end. Nothing happens while a backup runs.
  Future<void> forgetEnd();
}

/// For the platforms that can't make full backups (yet).
class NoFullBackupService implements FullBackupService {
  const NoFullBackupService();

  @override
  bool get isAvailable => false;

  @override
  Stream<FullBackupState?> get states => Stream.value(null);

  @override
  Future<bool> start(FullBackupRequest request) async =>
      throw const FullBackupException('This platform makes no full backups');

  @override
  Future<void> stop() async {}

  @override
  Future<void> forgetEnd() async {}
}
