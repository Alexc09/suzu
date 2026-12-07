import 'package:flutter/services.dart';

import '../../data/backup/backup_folder.dart';
import '../../data/backup/tag_backup_file.dart';
import '../../data/clock.dart';
import '../../data/playlist_import/playlist_importer.dart' show BackgroundRunner;
import '../../data/repositories/library_repository.dart';
import '../../data/tag_edit/song_tag_row.dart';
import '../../platform/backup_folder_service.dart';
import '../../platform/tag_editor_service.dart';
import 'edited_song.dart';
import 'tag_edit_plan.dart';

/// A song that was not changed, and why. `rescuedPath`: see [TagWriteResult].
typedef FailedTagChange = ({SongTagChange change, TagFileProblem problem, String? rescuedPath});

/// What a save did.
sealed class TagSaveOutcome {
  const TagSaveOutcome();
}

/// The old tags could not be backed up, so no file was touched. [isFolderUnavailable] is false
/// when no backup folder is chosen yet, true when the chosen one can't be written.
class TagSaveNeedsBackupFolder extends TagSaveOutcome {
  const TagSaveNeedsBackupFolder({required this.isFolderUnavailable});

  final bool isFolderUnavailable;
}

/// The files were written one by one: each one fully saved or left as it was.
class TagSaveDone extends TagSaveOutcome {
  const TagSaveDone({
    required this.saved,
    required this.failed,
    required this.backupFileName,
    required this.undo,
  });

  final List<SongTagChange> saved;
  final List<FailedTagChange> failed;

  /// The tag backup's name in the backup folder; null when no file could be tried.
  final String? backupFileName;

  /// Puts the saved songs' old tags back; empty when nothing was saved.
  final List<SongTagChange> undo;

  int get total => saved.length + failed.length;
}

/// The safe save (decision 2026-12-06): (1) back up the old tags of every song about to change
/// to `tags-….zip` in the backup folder, else write nothing; (2) ask once for access; (3) have the
/// player let go of the songs and write the files one by one; (4) update the saved songs' rows so the lists show the new tags. AI tags
/// and label fixes are not touched. Undo runs the same steps with the old values. A cover change
/// first reads the file's old pictures byte for byte, so Undo puts back exactly what was there;
/// a song whose pictures can't be read is not changed.
class TagSaveService {
  TagSaveService({
    required this._files,
    required this._backupFolder,
    required this._library,
    required this._clock,
    required this._runInBackground,
    this._releaseSongs = _noPlayer,
    this._reloadSongs = _noPlayer,
  });

  static Future<void> _noPlayer(Set<int> songIds) async {
    // No player wired in (tests).
  }

  final TagEditorService _files;
  final BackupFolder _backupFolder;
  final LibraryRepository _library;
  final Clock _clock;
  final BackgroundRunner _runInBackground;

  /// Before the files change and after: see `TagEditorSeams`.
  final Future<void> Function(Set<int> songIds) _releaseSongs;
  final Future<void> Function(Set<int> songIds) _reloadSongs;

  /// Saves [changes]. [onProgress] gets (files done, files to write) after each file.
  Future<TagSaveOutcome> save(
    List<SongTagChange> changes, {
    void Function(int done, int total)? onProgress,
  }) async {
    final failed = <FailedTagChange>[
      for (final change in changes)
        if (change.song.readProblem case final problem?)
          (change: change, problem: problem, rescuedPath: null),
    ];
    final writable = [
      for (final change in changes)
        if (change.song.readProblem == null) change,
    ];
    if (writable.isEmpty) {
      return TagSaveDone(saved: const [], failed: failed, backupFileName: null, undo: const []);
    }

    final String backupFileName;
    try {
      backupFileName = await _backUp(writable);
    } on BackupFolderNotChosenException {
      return const TagSaveNeedsBackupFolder(isFolderUnavailable: false);
    } on BackupFolderException {
      return const TagSaveNeedsBackupFolder(isFolderUnavailable: true);
    }

    final granted = await _files.requestWriteAccess([
      for (final change in writable) change.song.mediaStoreId,
    ]);
    final writtenIds = {
      for (final change in writable)
        if (granted.contains(change.song.mediaStoreId)) change.song.songId,
    };
    if (writtenIds.isNotEmpty) await _releaseSongs(writtenIds);
    final saved = <SongTagChange>[];
    final undo = <SongTagChange>[];
    for (final (index, change) in writable.indexed) {
      final mediaStoreId = change.song.mediaStoreId;
      final (:result, :oldPictures) = granted.contains(mediaStoreId)
          ? await _write(change)
          : (result: _notWritten(TagFileProblem.accessDenied), oldPictures: null);
      final problem = result.problem;
      if (problem == null) {
        saved.add(change);
        undo.add(_undoOf(change, oldPictures));
      } else {
        failed.add((change: change, problem: problem, rescuedPath: result.rescuedPath));
      }
      onProgress?.call(index + 1, writable.length);
    }

    await _library.updateSongRows({
      for (final change in saved)
        change.song.songId: songRowFromFileTags(_tagsAfter(change), fileName: change.song.fileName),
    });
    if (writtenIds.isNotEmpty) await _reloadSongs(writtenIds);
    return TagSaveDone(saved: saved, failed: failed, backupFileName: backupFileName, undo: undo);
  }

  /// Writes one file. With a cover change, its old pictures are read first and returned for
  /// Undo; when they can't be read the file is left alone.
  Future<({TagWriteResult result, List<FilePicture>? oldPictures})> _write(
    SongTagChange change,
  ) async {
    final mediaStoreId = change.song.mediaStoreId;
    List<FilePicture>? oldPictures;
    if (change.newPictures != null) {
      try {
        oldPictures = await _files.readPictures(mediaStoreId);
      } on PlatformException {
        return (result: _notWritten(TagFileProblem.readFailed), oldPictures: null);
      }
    }
    final result = await _files.writeTags(
      mediaStoreId,
      change.newTags,
      pictures: change.newPictures,
    );
    return (result: result, oldPictures: oldPictures);
  }

  static TagWriteResult _notWritten(TagFileProblem problem) =>
      (problem: problem, rescuedPath: null);

  Future<String> _backUp(List<SongTagChange> changes) async {
    if (await _backupFolder.chosen() == null) throw const BackupFolderNotChosenException();
    final taken = {for (final file in await _backupFolder.listFiles()) file.name};
    final now = _clock();
    final backup = TagBackup(
      createdAt: now,
      songs: [
        for (final change in changes)
          TagBackupSong(
            mediaStoreId: change.song.mediaStoreId,
            path: change.song.path,
            tags: change.song.fileTags,
            pictures: await _picturesOf(change.song),
          ),
      ],
    );
    final bytes = await _runInBackground(() => encodeTagBackupZip(backup));
    return _backupFolder.writeFile(tagBackupFileName(now, takenNames: taken), bytes);
  }

  /// The song file's covers for the tag backup. A file whose pictures can't be read is backed up
  /// with its tags only.
  Future<List<FilePicture>> _picturesOf(EditedSong song) async {
    if (!_files.canEditCovers || song.pictureCount == 0) return const [];
    try {
      return await _files.readPictures(song.mediaStoreId);
    } on PlatformException {
      return const [];
    }
  }

  static Map<String, List<String>> _tagsAfter(SongTagChange change) =>
      {...change.song.fileTags, ...change.newTags}..removeWhere((_, values) => values.isEmpty);

  /// The change that puts [change]'s song back: from its new tags to the old values of the
  /// tags that changed, and to [oldPictures] when the cover changed.
  static SongTagChange _undoOf(SongTagChange change, List<FilePicture>? oldPictures) =>
      SongTagChange(
        song: EditedSong(
          songId: change.song.songId,
          mediaStoreId: change.song.mediaStoreId,
          listTitle: change.song.listTitle,
          path: change.song.path,
          relativePath: change.song.relativePath,
          fileName: change.song.fileName,
          fileTags: _tagsAfter(change),
          pictureCount: change.newPictures?.length ?? change.song.pictureCount,
        ),
        newTags: {
          for (final key in change.newTags.keys) key: change.song.fileTags[key] ?? const [],
        },
        newPictures: oldPictures,
      );
}
