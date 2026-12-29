import 'package:flutter/foundation.dart';

import '../../../data/backup/backup_document.dart';
import '../../../data/backup/song_restore_result.dart';
import '../../../platform/song_restore_service.dart';

/// Where the restore of a backup with songs is, for the screens.
@immutable
sealed class SongRestoreStage {
  const SongRestoreStage();
}

/// "Bringing back your songs".
class BringingSongsBack extends SongRestoreStage {
  const BringingSongsBack(this.progress, {this.isStopping = false});

  final SongRestoreRunning progress;
  final bool isStopping;
}

/// "Restoring your playlists…": Suzu looks for the songs, then replaces the user's data.
class RestoringPlaylists extends SongRestoreStage {
  const RestoringPlaylists();
}

/// Not all songs came back. No playlists wait, and nothing was replaced.
class SongsNotAllBack extends SongRestoreStage {
  const SongsNotAllBack(this.end);
  final SongRestoreEnd end;
}

/// "Your songs are back. Restore your playlists too?"
class PlaylistsWait extends SongRestoreStage {
  const PlaylistsWait(this.id, {this.document});

  final String id;

  /// What comes back; null when it could not be read now.
  final BackupDocument? document;
}

class RestoredSongsNotFound extends SongRestoreStage {
  const RestoredSongsNotFound(this.missing);
  final RestoreMissesSongs missing;
}

class PlaylistsNotRestored extends SongRestoreStage {
  const PlaylistsNotRestored(this.reason);
  final RestoreNotFinishedReason reason;
}

/// "Backup restored".
class AllRestored extends SongRestoreStage {
  const AllRestored(this.result, {this.fileName});

  final SongRestoreResult result;

  /// Null when the restore started in an earlier run of the app.
  final String? fileName;
}

/// An earlier run of the app restored everything, and was closed before it could tell. What came back
/// is not known any more.
class AllRestoredEarlier extends SongRestoreStage {
  const AllRestoredEarlier();
}

extension SongRestoreStageTelling on SongRestoreStage {
  bool get isBusy => this is BringingSongsBack || this is RestoringPlaylists;

  /// Nothing more than a message to tell: no sheet.
  bool get isOnlyMessage => switch (this) {
    SongsNotAllBack(end: SongRestoreStopped()) || AllRestoredEarlier() => true,
    _ => false,
  };

  /// Has a sheet that the user should see.
  bool get hasSheetToShow => !isBusy && !isOnlyMessage;
}
