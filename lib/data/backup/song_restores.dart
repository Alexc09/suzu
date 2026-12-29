import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show debugPrint;

import '../../platform/audio_permission_denied_exception.dart';
import '../../platform/full_backup_service.dart' show FullBackupLimits;
import '../../platform/music_folder_rules.dart' show parentFolder;
import '../../platform/phone_full.dart';
import '../../platform/song_restore_service.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
import 'backup_document.dart';
import 'backup_file_exception.dart';
import 'backup_folder.dart';
import 'backup_service.dart';
import 'backup_zip.dart';
import 'placed_songs.dart';
import 'restore_library.dart';
import 'restored_song_names.dart';
import 'restored_songs_finder.dart';
import 'song_restore_result.dart';

/// Restores a backup with songs in it: [open], [start], and when the songs are back [finish], also in
/// a later run of the app. The playlists and the rest of the user's data are replaced last, and only
/// when the library has the songs.
class SongRestores {
  SongRestores({
    required this._service,
    required AppDatabase db,
    required RestoreLibrary library,
    required this._tuning,
    required this._folder,
    required this._readFile,
    required this._restoreUserData,
    required this._undoUserData,
    required this._hasMusicAccess,
  }) : _finder = RestoredSongsFinder(library, db, _tuning, _hasMusicAccess);

  final SongRestoreService _service;
  final BackupTuning _tuning;
  final RestoredSongsFinder _finder;
  final BackupFolder Function() _folder;

  /// `BackupService.readFile`.
  final Future<BackupDocument> Function(String path) _readFile;

  /// All or nothing, and the screens show it afterwards.
  final Future<RestoreOutcome> Function(BackupDocument document) _restoreUserData;
  final Future<void> Function(RestoreOutcome outcome) _undoUserData;
  final Future<bool> Function() _hasMusicAccess;

  Future<FinishedRestore>? _finishing;
  bool _isStarting = false;

  /// Restores whose data is in, but that could not be forgotten.
  final Set<String> _doneIds = {};

  /// Looks into [fileName] of the backup folder; see [open].
  Future<PickedRestore> openFromFolder(String fileName) async {
    if (!_service.isAvailable) return const PickedRestoreUsualWay();
    final folder = _folder();
    final String? address;
    try {
      final chosen = await folder.chosen();
      address = chosen == null ? null : await _service.addressInFolder(chosen.treeUri, fileName);
    } on SongRestoreException catch (error) {
      debugPrint('Restore: $error');
      return PickedRestoreUnreadable(isPhoneFull: meansPhoneIsFull(error));
    }
    return open(address, copy: () => folder.copyFile(fileName, maxBytes: _tuning.maxFileBytes));
  }

  /// Looks into the file at [address] and changes nothing. Comes before anything copies the file, as
  /// one with songs can be larger than the phone's free room. [copy] makes the app's own copy, null when
  /// the file is too big for a backup without songs; only a file from a cloud app needs it.
  Future<PickedRestore> open(String? address, {required Future<String?> Function() copy}) async {
    if (!_service.isAvailable || address == null) return const PickedRestoreUsualWay();
    final PickedBackupContent content;
    try {
      content = await _service.open(address, _limits);
    } on SongRestoreException catch (error) {
      debugPrint('Restore: $error');
      return PickedRestoreUnreadable(isPhoneFull: meansPhoneIsFull(error));
    }
    return switch (content) {
      PickedFullBackup() => _openWithSongs(address, content),
      PickedWithoutSongs(:final kind) => switch (kind) {
        PickedWithoutSongsKind.small => const PickedRestoreUsualWay(),
        PickedWithoutSongsKind.noBackup => const PickedRestoreWrongFile(
          BackupFileProblem.notABackup,
        ),
        PickedWithoutSongsKind.damaged => const PickedRestoreWrongFile(BackupFileProblem.damaged),
        PickedWithoutSongsKind.newerVersion => const PickedRestoreWrongFile(
          BackupFileProblem.newerVersion,
        ),
        PickedWithoutSongsKind.notSeekable => _openCopy(copy),
      },
    };
  }

  Future<PickedRestore> _openWithSongs(String address, PickedFullBackup content) async {
    var isKept = false;
    try {
      if (!await _hasMusicAccess()) return const PickedRestoreNeedsMusicAccess();
      final picked = PickedRestoreWithSongs(
        address: address,
        document: await _readFile(content.smallZipPath),
        content: content,
        canRestoreSongs: await _service.canRestoreSongs(),
      );
      isKept = true;
      return picked;
    } on BackupFileException catch (error) {
      return PickedRestoreWrongFile(error.problem);
    } on Exception catch (error) {
      debugPrint('Restore: $error');
      return PickedRestoreUnreadable(isPhoneFull: meansPhoneIsFull(error));
    } finally {
      if (!isKept) _delete(content.smallZipPath);
    }
  }

  /// The usual way restores a backup with songs without them, so a copy that has some must not go
  /// there unsaid.
  Future<PickedRestore> _openCopy(Future<String?> Function() copy) async {
    String? copyPath;
    var isKept = false;
    try {
      copyPath = await copy();
      if (copyPath == null || await _holdsSongs(copyPath)) {
        return const PickedRestoreSaveToPhoneFirst();
      }
      isKept = true;
      return PickedRestoreUsualWay(copyPath: copyPath);
    } on Exception catch (error) {
      debugPrint('Restore: $error');
      return PickedRestoreUnreadable(isPhoneFull: meansPhoneIsFull(error));
    } finally {
      if (!isKept && copyPath != null) _delete(copyPath);
    }
  }

  static Future<bool> _holdsSongs(String path) => Isolate.run(() => holdsMusicList(path));

  /// After "Cancel", or when only the user's data of [picked] was restored. Does nothing once the
  /// restore of the songs has started: the file has moved away then.
  void close(PickedRestoreWithSongs picked) => _delete(picked.content.smallZipPath);

  /// What can't be deleted only takes room: it is in the cache.
  static void _delete(String path) {
    try {
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    } on FileSystemException catch (error) {
      debugPrint('Restore: could not delete the copy of the backup: $error');
    }
  }

  /// Starts bringing the songs back; the user's data comes with [finish]. False while a backup or a
  /// restore runs: [picked] can be started later. Throws [SongRestoreException].
  Future<bool> start(PickedRestoreWithSongs picked) async {
    if (_isStarting || _finishing != null) return false;
    _isStarting = true;
    try {
      return await _service.start(
        address: picked.address,
        smallZipPath: picked.content.smallZipPath,
        songCount: picked.content.counts.toAdd,
        limits: _limits,
      );
    } finally {
      _isStarting = false;
    }
  }

  SongRestoreLimits get _limits => SongRestoreLimits(
    zip: FullBackupLimits(
      maxFiles: _tuning.maxFullBackupFiles,
      maxListBytes: _tuning.maxFullBackupListBytes,
      maxNamePartBytes: _tuning.maxFullBackupNameBytes,
      maxNameParts: _tuning.maxFullBackupNameParts,
    ),
    maxMusicListBytes: _tuning.maxFullBackupMusicListBytes,
    maxBackupBytes: _tuning.maxBackupJsonBytes,
    maxAnalysisBytes: _tuning.maxAnalysisBytes,
    maxEmbeddingsBytes: _tuning.maxAnalysisBytes,
    maxChordsBytes: _tuning.maxChordsBytes,
  );

  /// See [SongRestoreService.states].
  Stream<SongRestoreState?> get states => _service.states;

  /// Songs that are back stay. Answers after the end was told.
  Future<void> stop() => _service.stop();

  /// The user has seen the end of bringing the songs back. Playlists that wait still wait.
  Future<void> forgetEnd() => _service.forgetEnd();

  /// The restore whose playlists wait, for "Restore your playlists too?"; null while songs are still
  /// coming. Throws [SongRestoreException].
  Future<UnfinishedRestore?> unfinished() async {
    if (await _areSongsComing()) return null;
    final waiting = await _service.unfinished();
    return waiting == null || _doneIds.contains(waiting.id) ? null : waiting;
  }

  Future<bool> _areSongsComing() async =>
      _isStarting || await _service.states.first is SongRestoreRunning;

  /// "Not now": the songs stay, the playlists of [id] don't come any more. False while [finish] runs:
  /// nothing is forgotten then. Throws [SongRestoreException].
  Future<bool> dismissUnfinished(String id) async {
    if (_finishing != null) return false;
    await _service.forgetUnfinished(id);
    return true;
  }

  /// Takes back what [finish] did to the user's own data. The songs and folders stay.
  Future<void> undo(SongRestoreResult result) => _undoUserData(result.userData);

  /// Waits until the library has the songs, then restores the user's data. Can take half a minute. A
  /// second call joins the first. Never throws.
  ///
  /// [without] is what an earlier call answered, when the user chose to go on without those songs. When
  /// other songs are missing by then, it stops again and names all of them.
  Future<FinishedRestore> finish({RestoreMissesSongs? without}) =>
      _finishing ??= _finish(without).whenComplete(() => _finishing = null);

  Future<FinishedRestore> _finish(RestoreMissesSongs? without) async {
    final UnfinishedRestore? waiting;
    final BackupDocument document;
    final List<RestoredSong> songs;
    try {
      if (await _areSongsComing()) {
        return const RestoreNotFinished(RestoreNotFinishedReason.songsStillComing);
      }
      waiting = await unfinished();
      if (waiting == null) return const NothingToFinish();
      document = await _readFile(waiting.smallZipPath);
      songs = [
        for (var i = 0; i < waiting.pieceCount; i++) ...await _service.placedSongs(waiting.id, i),
      ];
    } on Object catch (error) {
      debugPrint('Restore: what waits can not be read: $error');
      return const RestoreNotFinished(RestoreNotFinishedReason.backupUnreadable);
    }

    final agreed = {
      if (without != null && without.restoreId == waiting.id)
        for (final song in without.songs) song.pathHere,
    };
    final RestoredSongsSearch search;
    try {
      search = await _finder.find(songs.whereType<PlacedSong>().toList(), agreed: agreed);
    } on AudioPermissionDeniedException {
      return const RestoreNotFinished(RestoreNotFinishedReason.noMusicAccess);
    } on Object catch (error) {
      debugPrint('Restore: could not look for the restored songs: $error');
      return const RestoreNotFinished(RestoreNotFinishedReason.scanFailed);
    }
    final names = RestoredSongNames(document);
    switch (search) {
      case LibraryNotRead(:final reason):
        return RestoreNotFinished(reason);
      case LibraryRead(:final missing) when missing.any((song) => !agreed.contains(song.pathHere)):
        return RestoreMissesSongs(
          restoreId: waiting.id,
          songs: [for (final song in missing) (name: names.of(song), pathHere: song.pathHere)],
        );
      case final LibraryRead library:
        return _restoreData(waiting.id, document, songs, library, names);
    }
  }

  /// The only place that replaces the user's data, and that forgets the restore.
  Future<FinishedRestore> _restoreData(
    String id,
    BackupDocument document,
    List<RestoredSong> songs,
    LibraryRead library,
    RestoredSongNames names,
  ) async {
    final RestoreOutcome userData;
    try {
      userData = await _restoreUserData(withPlacedSongs(document, songs));
    } on Object catch (error) {
      debugPrint("Restore: the user's data could not be restored: $error");
      return const RestoreNotFinished(RestoreNotFinishedReason.notSaved);
    }
    try {
      await _service.forgetUnfinished(id);
    } on Object catch (error) {
      // The data is in. At worst the app's next start offers it again, which changes nothing then.
      debugPrint('Restore: the finished restore could not be forgotten: $error');
      _doneIds.add(id);
    }
    return RestoreDone(_resultOf(songs, library, names, userData));
  }

  static SongRestoreResult _resultOf(
    List<RestoredSong> songs,
    LibraryRead library,
    RestoredSongNames names,
    RestoreOutcome userData,
  ) {
    final notFound = {for (final song in library.missing) song.pathHere};
    final here = <PlacedSong>[];
    final leftOut = <LeftOutOfRestore>[];
    for (final song in songs) {
      switch (song) {
        case LeftOutSong(:final reason, :final fileInTheWay):
          leftOut.add((
            name: names.of(song),
            reason: _reasonOf(reason),
            fileInTheWay: reason == SongLeftOutReason.inTheWay ? fileInTheWay : null,
          ));
        case PlacedSong(:final pathHere) when notFound.contains(pathHere):
          leftOut.add((name: names.of(song), reason: LeftOutReason.notFound, fileInTheWay: null));
        case PlacedSong():
          here.add(song);
      }
    }
    List<RestoreSongName> namesWhere(bool Function(PlacedSong song) test) => [
      for (final song in here)
        if (test(song)) names.of(song),
    ];
    return SongRestoreResult(
      added: here.where((song) => song.isNew).length,
      hereAlready: here.where((song) => !song.isNew).length,
      leftOut: leftOut,
      switchedOnFolders: [
        for (final path in library.switchedOn.keys.toList()..sort())
          (path: path, wasOffByUser: library.switchedOn[path]!),
      ],
      movedToMusic: namesWhere(
        (song) =>
            song.isNew &&
            songPlaceOf(song.path)?.relativePath != songPlaceOf(song.pathHere)?.relativePath,
      ),
      notShownAsMusic: namesWhere((song) => isHiddenFromMusic(song.pathHere)),
      inFoldersOff: namesWhere((song) => library.keptOff.contains(parentFolder(song.pathHere))),
      userData: userData,
    );
  }

  static LeftOutReason _reasonOf(SongLeftOutReason reason) => switch (reason) {
    SongLeftOutReason.damaged => LeftOutReason.damaged,
    SongLeftOutReason.noSong => LeftOutReason.noSong,
    SongLeftOutReason.notSupported => LeftOutReason.notSupported,
    SongLeftOutReason.inTheWay => LeftOutReason.inTheWay,
    SongLeftOutReason.writeFailed => LeftOutReason.writeFailed,
    SongLeftOutReason.neverInBackup => LeftOutReason.neverInBackup,
  };
}
