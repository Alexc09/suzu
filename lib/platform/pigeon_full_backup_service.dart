import 'dart:async';

import 'package:flutter/services.dart';

import 'bridge/bridge.g.dart' as pg;
import 'bridge/bridge_converters.dart';
import 'full_backup_service.dart';

/// [FullBackupService] backed by the Kotlin FullBackupBridge.
class PigeonFullBackupService implements FullBackupService, pg.FullBackupEvents {
  PigeonFullBackupService({pg.FullBackupHostApi? hostApi})
    : _hostApi = hostApi ?? pg.FullBackupHostApi() {
    pg.FullBackupEvents.setUp(this);
  }

  /// The error code the Kotlin side sends (FullBackupBridge.ERROR_CODE).
  static const String _errorCode = 'full-backup';

  final pg.FullBackupHostApi _hostApi;
  final _changes = StreamController<FullBackupState?>.broadcast(sync: true);

  void dispose() {
    pg.FullBackupEvents.setUp(null);
    _changes.close();
  }

  @override
  bool get isAvailable => true;

  /// Listens before it asks: Kotlin never sends an older state after its answer.
  @override
  late final Stream<FullBackupState?> states = Stream.multi((listener) {
    final changes = _changes.stream.listen(listener.add, onDone: listener.close);
    listener.onCancel = changes.cancel;
    _stateNow().then(listener.add, onError: listener.addError);
  }, isBroadcast: true);

  Future<FullBackupState?> _stateNow() async => switch (await _hostApi.state()) {
    final state? => _stateFrom(state),
    null => null,
  };

  @override
  void onFullBackupChanged(pg.FullBackupStateData state) => _changes.add(_stateFrom(state));

  @override
  Future<bool> start(FullBackupRequest request) async {
    try {
      return await _hostApi.startBackup(
        pg.FullBackupRequestData(
          smallZipPath: request.smallZipPath,
          treeUri: request.treeUri,
          songs: [
            for (final song in request.songs)
              pg.FullBackupSongData(
                mediaStoreId: song.mediaStoreId,
                path: song.path,
                title: song.title,
                isMissing: song.isMissing,
              ),
          ],
          songBytes: request.songBytes,
          limits: pg.FullBackupLimitsData(
            maxEntries: request.limits.maxFiles,
            maxListBytes: request.limits.maxListBytes,
            maxNamePartBytes: request.limits.maxNamePartBytes,
            maxNameParts: request.limits.maxNameParts,
          ),
          maxMusicListBytes: request.maxMusicListBytes,
        ),
      );
    } on PlatformException catch (error) {
      if (error.code != _errorCode) rethrow;
      throw FullBackupException(error.message ?? error.code);
    }
  }

  @override
  Future<void> stop() => _hostApi.stop();

  /// Kotlin tells of no change to "nothing to tell", so the listeners get it from here.
  @override
  Future<void> forgetEnd() async {
    await _hostApi.forgetEnd();
    final state = await _stateNow();
    if (!_changes.isClosed) _changes.add(state);
  }
}

/// Which fields are filled for which end: `FullBackupStateData` in pigeons/bridge.dart.
FullBackupState _stateFrom(pg.FullBackupStateData data) {
  final folder = switch (data.folder) {
    final folder? => exportFolderFromBridge(folder),
    null => null,
  };
  final leftOut = [
    for (final song in data.leftOut)
      FullBackupLeftOut(path: song.path, title: song.title, reason: song.reason),
  ];
  return switch (data.end) {
    null => FullBackupRunning(
      folder: folder,
      songCount: data.songCount!,
      songsDone: data.songsDone!,
      percent: data.percent ?? 0,
      isPreparing: data.percent == null,
    ),
    pg.FullBackupEndData.saved => FullBackupSaved(
      folder: folder,
      fileName: data.fileName!,
      songCount: data.songCount!,
      sizeBytes: data.savedBytes!,
      leftOut: leftOut,
    ),
    pg.FullBackupEndData.noRoom => FullBackupNoRoom(
      folder: folder,
      neededBytes: data.neededBytes!,
      freeBytes: data.freeBytes,
    ),
    pg.FullBackupEndData.cardLimit => FullBackupCardLimit(
      folder: folder,
      neededBytes: data.neededBytes!,
    ),
    pg.FullBackupEndData.folderGone => FullBackupFolderGone(folder: folder),
    pg.FullBackupEndData.noSongReadable => FullBackupNoSongReadable(
      folder: folder,
      leftOut: leftOut,
    ),
    pg.FullBackupEndData.stopped => FullBackupStopped(folder: folder),
    pg.FullBackupEndData.cutOff => FullBackupCutOff(folder: folder, fileName: data.fileName),
    pg.FullBackupEndData.failed => FullBackupFailed(folder: folder),
  };
}
