import 'dart:async';

import 'package:flutter/services.dart';

import 'bridge/bridge.g.dart' as pg;
import 'phone_full.dart';
import 'song_restore_service.dart';

/// [SongRestoreService] backed by the Kotlin SongRestoreBridge.
class PigeonSongRestoreService implements SongRestoreService, pg.SongRestoreEvents {
  PigeonSongRestoreService({pg.SongRestoreHostApi? hostApi})
    : _hostApi = hostApi ?? pg.SongRestoreHostApi() {
    pg.SongRestoreEvents.setUp(this);
  }

  /// The error code the Kotlin side sends (SongRestoreBridge.ERROR_CODE).
  static const String _errorCode = 'song-restore';

  final pg.SongRestoreHostApi _hostApi;
  final _changes = StreamController<SongRestoreState?>.broadcast(sync: true);

  void dispose() {
    pg.SongRestoreEvents.setUp(null);
    _changes.close();
  }

  static Future<T> _asked<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (error) {
      final isPhoneFull = meansPhoneIsFull(error);
      if (error.code != _errorCode && !isPhoneFull) rethrow;
      throw SongRestoreException(error.message ?? error.code, isPhoneFull: isPhoneFull);
    }
  }

  @override
  bool get isAvailable => true;

  @override
  Future<bool> canRestoreSongs() => _asked(_hostApi.canRestoreSongs);

  @override
  Future<String?> addressInFolder(String treeUri, String fileName) =>
      _asked(() => _hostApi.addressInFolder(treeUri, fileName));

  @override
  Future<PickedBackupContent> open(String address, SongRestoreLimits limits) =>
      _asked(() async => _contentFrom(await _hostApi.openBackup(address, _limitsData(limits))));

  @override
  Future<bool> start({
    required String address,
    required String smallZipPath,
    required int songCount,
    required SongRestoreLimits limits,
  }) => _asked(
    () => _hostApi.startRestore(
      pg.SongRestoreRequestData(
        uri: address,
        smallZipPath: smallZipPath,
        songCount: songCount,
        limits: _limitsData(limits),
      ),
    ),
  );

  /// Listens before it asks: Kotlin never sends an older state after its answer.
  @override
  late final Stream<SongRestoreState?> states = Stream.multi((listener) {
    final changes = _changes.stream.listen(listener.add, onDone: listener.close);
    listener.onCancel = changes.cancel;
    _stateNow().then(listener.add, onError: listener.addError);
  }, isBroadcast: true);

  Future<SongRestoreState?> _stateNow() => _asked(
    () async => switch (await _hostApi.restoreState()) {
      final state? => _stateFrom(state),
      null => null,
    },
  );

  @override
  void onSongRestoreChanged(pg.SongRestoreStateData state) => _changes.add(_stateFrom(state));

  @override
  Future<void> stop() => _asked(_hostApi.stopRestore);

  /// Kotlin tells of no change to "nothing to tell", so the listeners get it from here.
  @override
  Future<void> forgetEnd() async {
    await _asked(_hostApi.forgetRestoreEnd);
    final state = await _stateNow();
    if (!_changes.isClosed) _changes.add(state);
  }

  @override
  Future<UnfinishedRestore?> unfinished() => _asked(
    () async => switch (await _hostApi.unfinishedRestore()) {
      final data? => UnfinishedRestore(
        id: data.id,
        smallZipPath: data.smallZipPath,
        pieceCount: data.pieceCount,
        added: data.added,
        hereAlready: data.hereAlready,
        leftOut: data.leftOut,
      ),
      null => null,
    },
  );

  @override
  Future<List<RestoredSong>> placedSongs(String id, int index) => _asked(
    () async => [for (final song in await _hostApi.placedSongs(id, index)) _songFrom(song)],
  );

  @override
  Future<void> forgetUnfinished(String id) => _asked(() => _hostApi.forgetUnfinishedRestore(id));
}

pg.SongRestoreLimitsData _limitsData(SongRestoreLimits limits) => pg.SongRestoreLimitsData(
  zip: pg.FullBackupLimitsData(
    maxEntries: limits.zip.maxFiles,
    maxListBytes: limits.zip.maxListBytes,
    maxNamePartBytes: limits.zip.maxNamePartBytes,
    maxNameParts: limits.zip.maxNameParts,
  ),
  maxMusicListBytes: limits.maxMusicListBytes,
  maxBackupBytes: limits.maxBackupBytes,
  maxAnalysisBytes: limits.maxAnalysisBytes,
  maxEmbeddingsBytes: limits.maxEmbeddingsBytes,
  maxChordsBytes: limits.maxChordsBytes,
);

PickedBackupContent _contentFrom(pg.OpenedBackupData data) => switch (data.kind) {
  pg.OpenedBackupKind.full => PickedFullBackup(
    smallZipPath: data.smallZipPath!,
    counts: _countsFrom(data.counts!),
    damagedFiles: data.damagedFiles,
    neverInBackup: data.neverInBackup,
  ),
  pg.OpenedBackupKind.small => const PickedWithoutSongs(PickedWithoutSongsKind.small),
  pg.OpenedBackupKind.noBackup => const PickedWithoutSongs(PickedWithoutSongsKind.noBackup),
  pg.OpenedBackupKind.damaged => const PickedWithoutSongs(PickedWithoutSongsKind.damaged),
  pg.OpenedBackupKind.newerVersion => const PickedWithoutSongs(PickedWithoutSongsKind.newerVersion),
  pg.OpenedBackupKind.notSeekable => const PickedWithoutSongs(PickedWithoutSongsKind.notSeekable),
};

SongRestoreCounts _countsFrom(pg.SongRestoreCountsData data) => SongRestoreCounts(
  toAdd: data.toAdd,
  hereAlready: data.hereAlready,
  inTheWay: data.inTheWay,
  twins: data.twins,
  notRestorable: data.notRestorable,
  toOtherFolder: data.toOtherFolder,
  songBytes: data.songBytes,
  neededBytes: data.neededBytes,
  freeBytes: data.freeBytes,
  hasRoom: data.hasRoom,
);

/// Which fields are filled for which end: `SongRestoreStateData` in pigeons/bridge.dart.
SongRestoreState _stateFrom(pg.SongRestoreStateData data) => switch (data.end) {
  null => SongRestoreRunning(
    songCount: data.songCount!,
    songsDone: data.songsDone!,
    percent: data.percent!,
  ),
  pg.SongRestoreEndData.songsBack => SongRestoreSongsBack(addedSongs: data.addedSongs),
  pg.SongRestoreEndData.noRoom => SongRestoreNoRoom(
    addedSongs: data.addedSongs,
    neededBytes: data.neededBytes!,
    freeBytes: data.freeBytes,
  ),
  pg.SongRestoreEndData.zipGone => SongRestoreFileGone(addedSongs: data.addedSongs),
  pg.SongRestoreEndData.stopped => SongRestoreStopped(addedSongs: data.addedSongs),
  pg.SongRestoreEndData.cutOff => SongRestoreCutOff(addedSongs: data.addedSongs),
  pg.SongRestoreEndData.failed => SongRestoreFailed(addedSongs: data.addedSongs),
};

RestoredSong _songFrom(pg.PlacedSongData data) => switch (data.pathHere) {
  final pathHere? => PlacedSong(path: data.path, pathHere: pathHere, isNew: data.isNew),
  null => LeftOutSong(
    path: data.path,
    reason: switch (data.reason!) {
      pg.SongLeftOutReason.damaged => SongLeftOutReason.damaged,
      pg.SongLeftOutReason.noSong => SongLeftOutReason.noSong,
      pg.SongLeftOutReason.notSupported => SongLeftOutReason.notSupported,
      pg.SongLeftOutReason.inTheWay => SongLeftOutReason.inTheWay,
      pg.SongLeftOutReason.writeFailed => SongLeftOutReason.writeFailed,
      pg.SongLeftOutReason.neverInBackup => SongLeftOutReason.neverInBackup,
    },
    fileInTheWay: data.fileInTheWay,
  ),
};
