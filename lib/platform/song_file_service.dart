import 'package:flutter/foundation.dart';

import 'models.dart';

/// Why a song file could not be saved. No half file is left behind in any case.
enum SongFileProblem {
  /// A file of that name is in the folder. Nothing is ever written over.
  nameTaken,
  noSpace,

  /// The folder is gone, or the app may not (or no longer) write there.
  folderUnavailable,
  songUnreadable,

  /// The phone can't read or write this kind of file.
  notSupported,

  /// The storage can't hold a file of this size (4 GB on many SD cards).
  tooLarge,
  writeFailed,
}

class SongFileException implements Exception {
  const SongFileException(this.problem, {this.message});

  final SongFileProblem problem;

  /// Technical detail for logs, not for the screen.
  final String? message;

  @override
  String toString() => 'SongFileException(${problem.name}): $message';
}

/// The file a song would become now, at the speed set now.
@immutable
class SongFilePlan {
  const SongFilePlan({
    required this.extension,
    required this.expectedBytes,
    required this.neededBytes,
    this.kbps,
    this.freeBytes,
    this.problem,
  });

  /// Without the dot: "mp3". The song's own type when it can't be saved ("wma"); empty when that is
  /// not known.
  final String extension;

  /// Null for a lossless file.
  final int? kbps;
  final int expectedBytes;

  /// Free room needed while saving; more than [expectedBytes].
  final int neededBytes;

  /// Null when the storage does not say.
  final int? freeBytes;

  /// What is in the way already. [SongFileProblem.folderUnavailable] for Music/Suzu means that
  /// this Android (9 and older) needs a folder from the folder picker.
  final SongFileProblem? problem;

  bool get hasRoom => freeBytes == null || freeBytes! >= neededBytes;
}

@immutable
class SongFileRequest {
  const SongFileRequest({
    required this.mediaStoreId,
    required this.songId,
    required this.title,
    required this.nameWithoutExtension,
    required this.withEqualizer,
    this.treeUri,
  });

  final int mediaStoreId;
  final int songId;

  /// The title tag of the new file.
  final String title;
  final String nameWithoutExtension;

  /// The folder, from the folder picker; null for Music/Suzu.
  final String? treeUri;
  final bool withEqualizer;
}

/// How far a save is, or how it ended: [isRunning], [isSaved], [problem], or else cancelled.
@immutable
class SongFileStatus {
  const SongFileStatus({
    required this.songId,
    required this.fileName,
    required this.percent,
    required this.isRunning,
    this.problem,
    this.savedMediaStoreId,
    this.savedBytes,
    this.folder,
    this.hasEqualizer = false,
  });

  final int songId;

  /// The name asked for, with its ending. Of a saved file the one it has: Android may add a number.
  final String fileName;

  /// Null while the song does not say how long it is, and after a save that did not work.
  final int? percent;
  final bool isRunning;
  final SongFileProblem? problem;

  /// Null also for a saved file that Android's media store does not know (yet).
  final int? savedMediaStoreId;

  /// Not null once the file is whole.
  final int? savedBytes;

  /// Where the file goes; null for Music/Suzu.
  final ExportFolder? folder;

  /// The user's equalizer goes into the file.
  final bool hasEqualizer;

  bool get isSaved => !isRunning && problem == null && savedBytes != null;
}

/// Saves a song as a new file with the effects, speed and pitch as they are heard now. The song
/// itself is only read. It goes on when the app is closed. A `treeUri` comes from the folder
/// picker; null is Music/Suzu.
abstract interface class SongFileService {
  /// Throws [SongFileException].
  Future<SongFilePlan> plan(int mediaStoreId, {String? treeUri});

  /// The names of all files in the folder, with their endings; none for a folder that is not
  /// there yet. Throws [SongFileException].
  Future<List<String>> namesIn({String? treeUri});

  /// Starts a save; [statuses] says how it goes on. False when another one is running: there is
  /// one at a time. After a save that failed with its file finished, the same request (maybe with
  /// another name or folder) only copies that file. Throws [SongFileException].
  Future<bool> start(SongFileRequest request);

  /// Stops the save that is running. Completes after its last status was sent.
  Future<void> cancel();

  /// The save that is running, also one from before the app was opened again; else null. One that
  /// has ended is sent to [statuses] first: once after each opening of the app, until [closed]. Not
  /// a cancelled one.
  Future<SongFileStatus?> status();

  /// Every step of a save, and how it ended.
  Stream<SongFileStatus> get statuses;

  /// The user has seen how the last save ended and is done with it: it is not told again at the next
  /// opening, and the finished file that is kept for another try is forgotten. Does nothing while a
  /// save runs.
  Future<void> closed();

  /// The name of a file that the app's end cut off, once. Its half file is deleted.
  Future<String?> takeInterrupted();
}
