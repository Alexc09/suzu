import 'package:flutter/foundation.dart';

import '../../platform/song_restore_service.dart';
import 'backup_document.dart';
import 'backup_file_exception.dart';
import 'backup_service.dart';

/// What a picked file is, for a restore.
sealed class PickedRestore {
  const PickedRestore();
}

/// A backup with songs, looked into: nothing is changed yet. Close it when no restore started.
class PickedRestoreWithSongs extends PickedRestore {
  const PickedRestoreWithSongs({
    required this.address,
    required this.document,
    required this.content,
    required this.canRestoreSongs,
  });

  final String address;

  /// The user's data in it, as in a backup without songs.
  final BackupDocument document;

  /// What a restore would do with the songs now.
  final PickedFullBackup content;

  /// False before Android 10: only [document] can be restored.
  final bool canRestoreSongs;
}

/// No songs in it, or nobody can tell: read it the usual way.
class PickedRestoreUsualWay extends PickedRestore {
  const PickedRestoreUsualWay({this.copyPath});

  /// The app's own copy of the file, when one was made already. The caller deletes it.
  final String? copyPath;
}

/// Without music access every song would count as in the way. Ask for it and open the file again.
class PickedRestoreNeedsMusicAccess extends PickedRestore {
  const PickedRestoreNeedsMusicAccess();
}

/// It has songs, or can have, but a cloud app gives it only from front to back: "Save this file to
/// your phone first".
class PickedRestoreSaveToPhoneFirst extends PickedRestore {
  const PickedRestoreSaveToPhoneFirst();
}

class PickedRestoreWrongFile extends PickedRestore {
  const PickedRestoreWrongFile(this.problem);
  final BackupFileProblem problem;
}

/// It can't be read now: gone, no access, or no room for the app's copy.
class PickedRestoreUnreadable extends PickedRestore {
  const PickedRestoreUnreadable({this.isPhoneFull = false});
  final bool isPhoneFull;
}

/// How `SongRestores.finish` ended.
sealed class FinishedRestore {
  const FinishedRestore();
}

/// The songs are in the library and the user's data is restored.
class RestoreDone extends FinishedRestore {
  const RestoreDone(this.result);
  final SongRestoreResult result;
}

/// No playlists wait.
class NothingToFinish extends FinishedRestore {
  const NothingToFinish();
}

/// Nothing of the user's data was replaced and the playlists still wait: it can be tried again.
class RestoreNotFinished extends FinishedRestore {
  const RestoreNotFinished(this.reason);
  final RestoreNotFinishedReason reason;
}

enum RestoreNotFinishedReason {
  /// Songs are still being brought back.
  songsStillComing,
  noMusicAccess,

  /// The library could not be read, or the folders could not be switched on.
  scanFailed,

  /// The app's own copy of the user's data, or its list of songs, can't be read.
  backupUnreadable,

  /// The user's data could not be saved, for example on a full phone. It is as before.
  notSaved,
}

/// As [RestoreNotFinished]: these restored songs are not in the library. Given back to
/// `SongRestores.finish`, it is the user's yes to go on without them.
class RestoreMissesSongs extends FinishedRestore {
  const RestoreMissesSongs({required this.restoreId, required this.songs});

  final String restoreId;
  final List<MissingRestoredSong> songs;
}

/// A song of the backup, named for the screen.
@immutable
class RestoreSongName {
  const RestoreSongName({required this.path, required this.title, this.artist = ''});

  /// On the phone that made the backup.
  final String path;

  /// The file's name when the backup knows no title.
  final String title;

  /// Can be empty.
  final String artist;
}

typedef MissingRestoredSong = ({RestoreSongName name, String pathHere});

/// Why a song of the backup is not in the library now.
enum LeftOutReason {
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

  /// It was never in the backup: it could not be read when that was made.
  neverInBackup,

  /// It was restored, but the library didn't find it, and the user went on without it.
  notFound,
}

/// [fileInTheWay] only for [LeftOutReason.inTheWay].
typedef LeftOutOfRestore = ({RestoreSongName name, LeftOutReason reason, String? fileInTheWay});

/// [wasOffByUser]: the user had switched the folder off; the restore put songs in it.
typedef SwitchedOnFolder = ({String path, bool wasOffByUser});

/// What a restore with songs did. [added], [hereAlready] and [leftOut] are all songs of the backup.
@immutable
class SongRestoreResult {
  const SongRestoreResult({
    required this.added,
    required this.hereAlready,
    required this.leftOut,
    required this.switchedOnFolders,
    required this.movedToMusic,
    required this.notShownAsMusic,
    required this.inFoldersOff,
    required this.userData,
  });

  final int added;
  final int hereAlready;
  final List<LeftOutOfRestore> leftOut;

  /// The folders that Suzu looks in since this restore, by path. Without those of an earlier try to
  /// finish it.
  final List<SwitchedOnFolder> switchedOnFolders;

  /// Of [added]: they are in another folder than before, as Android doesn't let the app write there.
  final List<RestoreSongName> movedToMusic;

  /// On the phone, but in a folder such as Ringtones that Android doesn't count as music.
  final List<RestoreSongName> notShownAsMusic;

  /// Of [hereAlready]: the user switched their folder off, and it stays off.
  final List<RestoreSongName> inFoldersOff;

  /// What came back of the user's own data, and what its Undo needs.
  final RestoreOutcome userData;
}
