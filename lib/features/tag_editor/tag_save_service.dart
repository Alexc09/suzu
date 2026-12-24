import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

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
/// to `tags-….zip` in the backup folder, else write nothing; (2) ask once for access; (3) write
/// the files one by one (Kotlin keeps the player off a file meanwhile, and it goes on where it
/// was); (4) update the saved songs' rows and the queue so both show the new tags. AI tags and
/// label fixes are not touched. Undo runs the same steps with the old values. A cover change
/// first reads the file's old pictures byte for byte, so Undo puts back exactly what was there.
/// A song whose pictures can't be read for the backup or for Undo is not changed.
class TagSaveService {
  TagSaveService({
    required this._files,
    required this._backupFolder,
    required this._library,
    required this._clock,
    required this._runInBackground,
    required this._temporaryFolder,
    this._showNewTags = _noPlayer,
    this._songFilesChanged = ignoreSongFilesChanged,
    this._coversChanged = _noCovers,
  });

  static Future<void> _noPlayer(Set<int> songIds) async {
    // No player wired in (tests).
  }

  static Future<void> _noCovers(List<int> mediaStoreIds) async {
    // No player wired in (tests).
  }

  final TagEditorService _files;
  final BackupFolder _backupFolder;
  final LibraryRepository _library;
  final Clock _clock;
  final BackgroundRunner _runInBackground;

  /// Where the tag backup is put together before it goes to the backup folder.
  final Future<Directory> Function() _temporaryFolder;

  /// See `TagEditorSeams.showNewTags`.
  final Future<void> Function(Set<int> songIds) _showNewTags;
  final SongFilesChanged _songFilesChanged;

  /// See `LibraryService.coversChanged`.
  final Future<void> Function(List<int> mediaStoreIds) _coversChanged;

  /// Saves [changes]. A song that fails, in whatever way, is reported and the next ones go on, so
  /// that what was changed always comes back with its Undo. [onProgress] gets (files done, files to write) after each file.
  Future<TagSaveOutcome> save(
    List<SongTagChange> changes, {
    void Function(int done, int total)? onProgress,
  }) async {
    final failed = <FailedTagChange>[
      for (final change in changes)
        if (change.song.readProblem case final problem?)
          (change: change, problem: problem, rescuedPath: null),
    ];
    var writable = [
      for (final change in changes)
        if (change.song.readProblem == null) change,
    ];
    if (writable.isEmpty) {
      return TagSaveDone(saved: const [], failed: failed, backupFileName: null, undo: const []);
    }

    final String? backupFileName;
    try {
      final backup = await _backUp(writable);
      backupFileName = backup.fileName;
      failed.addAll([
        for (final change in backup.leftOut)
          (change: change, problem: TagFileProblem.readFailed, rescuedPath: null),
      ]);
      writable = [
        for (final change in writable)
          if (!backup.leftOut.contains(change)) change,
      ];
    } on BackupFolderNotChosenException {
      return const TagSaveNeedsBackupFolder(isFolderUnavailable: false);
    } on BackupFolderException {
      return const TagSaveNeedsBackupFolder(isFolderUnavailable: true);
    } on FileSystemException catch (error) {
      debugPrint('Could not put the tag backup together: $error');
      return const TagSaveNeedsBackupFolder(isFolderUnavailable: true);
    }

    final fileName = backupFileName;
    if (fileName == null) {
      return TagSaveDone(saved: const [], failed: failed, backupFileName: null, undo: const []);
    }

    // Closing Android's question brings the app to the front, which can start a scan: one that listed
    // the songs before the write would put their old tags back.
    return _library.oneAtATime(() => _writeAll(writable, failed, fileName, onProgress: onProgress));
  }

  /// Asks for access, writes the files and shows the new tags. [failed]: the songs that failed before.
  Future<TagSaveDone> _writeAll(
    List<SongTagChange> writable,
    List<FailedTagChange> failed,
    String backupFileName, {
    void Function(int done, int total)? onProgress,
  }) async {
    final granted = await _requestWriteAccess([
      for (final change in writable) change.song.mediaStoreId,
    ]);
    // The songs of an album share one copy of their old cover.
    final sharedPictures = <FilePicture, FilePicture>{};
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
        undo.add(
          _undoOf(
            change,
            oldPictures
                ?.map((picture) => sharedPictures.putIfAbsent(picture, () => picture))
                .toList(),
          ),
        );
      } else {
        failed.add((change: change, problem: problem, rescuedPath: result.rescuedPath));
      }
      onProgress?.call(index + 1, writable.length);
    }

    await _showSaved(saved);
    return TagSaveDone(saved: saved, failed: failed, backupFileName: backupFileName, undo: undo);
  }

  Future<Set<int>> _requestWriteAccess(List<int> mediaStoreIds) async {
    try {
      return await _files.requestWriteAccess(mediaStoreIds);
    } on Exception catch (error) {
      debugPrint('Could not ask for access to the songs: $error');
      return const {};
    }
  }

  /// The lists and the player show the new tags. When this fails the files are changed all the same,
  /// and the next scan reads them.
  Future<void> _showSaved(List<SongTagChange> saved) async {
    if (saved.isEmpty) return;
    try {
      await _songFilesChanged([
        for (final change in saved) change.song.mediaStoreId,
      ], isSoundSame: true);
      await _library.updateSongRows({
        for (final change in saved)
          change.song.songId: songRowFromFileTags(
            _tagsAfter(change),
            fileName: change.song.fileName,
            disc: change.song.disc,
          ),
      });
      await _showNewCovers(saved);
      await _showNewTags({for (final change in saved) change.song.songId});
    } on Exception catch (error) {
      debugPrint('Could not show the new tags: $error');
    }
  }

  /// A song without a cover of its own shows one of its album. Kotlin knows of the saved songs already.
  Future<void> _showNewCovers(List<SongTagChange> saved) async {
    final withNewCover = [
      for (final change in saved)
        if (change.newPictures != null) change.song.mediaStoreId,
    ];
    if (withNewCover.isEmpty) return;
    final savedIds = {for (final change in saved) change.song.mediaStoreId};
    final others = (await _library.mediaStoreIdsOnAlbumsOf(withNewCover)).difference(savedIds);
    if (others.isNotEmpty) await _coversChanged(others.toList());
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
        // Undo needs them in memory: it can come long after the cache folder was emptied.
        oldPictures = await _files.withPictures(
          mediaStoreId,
          (pictures) async => [for (final picture in pictures) picture.inMemory()],
        );
      } on Exception {
        return (result: _notWritten(TagFileProblem.readFailed), oldPictures: null);
      }
    }
    try {
      final result = await _files.writeTags(
        mediaStoreId,
        change.newTags,
        pictures: change.newPictures,
      );
      return (result: result, oldPictures: oldPictures);
    } on Exception catch (error) {
      debugPrint('Could not write the tags of song $mediaStoreId: $error');
      return (result: _notWritten(TagFileProblem.writeFailed), oldPictures: null);
    }
  }

  static TagWriteResult _notWritten(TagFileProblem problem) =>
      (problem: problem, rescuedPath: null);

  /// Puts the backup together in a file of the app's own, song by song, so that memory does not
  /// grow with the number of covers, and then copies it to the backup folder. `leftOut`: the songs
  /// whose pictures can't be read. They are not in the backup, so they must not be changed. No
  /// file is made when that is every song.
  Future<({String? fileName, Set<SongTagChange> leftOut})> _backUp(
    List<SongTagChange> changes,
  ) async {
    if (await _backupFolder.chosen() == null) throw const BackupFolderNotChosenException();
    final taken = {for (final file in await _backupFolder.listFiles()) file.name};
    final now = _clock();
    final folder = (await _temporaryFolder()).createTempSync('tag-backup-');
    try {
      final path = p.join(folder.path, 'tags.zip');
      final runInBackground = _runInBackground;
      final writer = TagBackupWriter(
        path,
        createdAt: now,
        digestOf: (bytes) => _digestOf(bytes, runInBackground),
      );
      final leftOut = <SongTagChange>{};
      var isFinished = false;
      try {
        for (final change in changes) {
          try {
            await _addToBackup(writer, change.song);
          } on PicturesUnreadableException catch (error) {
            debugPrint('No tag backup of song ${change.song.mediaStoreId}: $error');
            leftOut.add(change);
          }
        }
        if (leftOut.length == changes.length) return (fileName: null, leftOut: leftOut);
        writer.finish();
        isFinished = true;
      } finally {
        if (!isFinished) writer.abandon();
      }
      final name = tagBackupFileName(now, takenNames: taken);
      return (fileName: await _backupFolder.writeFileFrom(name, path), leftOut: leftOut);
    } finally {
      folder.deleteSync(recursive: true);
    }
  }

  /// A method of its own, so that the background work takes only [bytes] along.
  static Future<String> _digestOf(Uint8List bytes, BackgroundRunner runInBackground) =>
      runInBackground(() => sha256.convert(bytes).toString());

  /// Adds [song]'s tags and covers to the backup, one picture in memory at a time. Throws
  /// [PicturesUnreadableException], and the song is then not in the backup.
  Future<void> _addToBackup(TagBackupWriter writer, EditedSong song) {
    Future<void> add(List<FilePicture> pictures) => writer.add(
      TagBackupSong(
        mediaStoreId: song.mediaStoreId,
        path: song.path,
        tags: song.fileTags,
        pictures: pictures,
      ),
    );
    if (!_files.canEditCovers || song.pictureCount == 0) return add(const []);
    return _files.withPictures(song.mediaStoreId, add);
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
          disc: change.song.disc,
        ),
        newTags: {
          for (final key in change.newTags.keys) key: change.song.fileTags[key] ?? const [],
        },
        newPictures: oldPictures,
      );
}
