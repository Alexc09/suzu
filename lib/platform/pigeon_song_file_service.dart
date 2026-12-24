import 'dart:async';

import 'package:flutter/services.dart';

import 'bridge/bridge.g.dart' as pg;
import 'bridge/bridge_converters.dart';
import 'song_file_service.dart';

/// [SongFileService] backed by the Kotlin SongFileBridge.
class PigeonSongFileService implements SongFileService, pg.SongFileEvents {
  PigeonSongFileService({pg.SongFileHostApi? hostApi})
    : _hostApi = hostApi ?? pg.SongFileHostApi() {
    pg.SongFileEvents.setUp(this);
  }

  final pg.SongFileHostApi _hostApi;
  final _statuses = StreamController<SongFileStatus>.broadcast(sync: true);

  @override
  Stream<SongFileStatus> get statuses => _statuses.stream;

  /// Sync, so that a save's last status is heard before [cancel] completes.
  @override
  void onSongFileStatus(pg.SongFileStatusData status) => _statuses.add(_statusOf(status));

  @override
  Future<SongFilePlan> plan(int mediaStoreId, {String? treeUri}) => _withProblems(() async {
    final plan = await _hostApi.plan(mediaStoreId, treeUri);
    return SongFilePlan(
      extension: plan.extension,
      kbps: plan.kbps,
      expectedBytes: plan.expectedBytes,
      neededBytes: plan.neededBytes,
      freeBytes: plan.freeBytes,
      problem: _problemOf(plan.problem),
    );
  });

  @override
  Future<List<String>> namesIn({String? treeUri}) => _withProblems(() => _hostApi.namesIn(treeUri));

  @override
  Future<bool> start(SongFileRequest request) => _withProblems(
    () => _hostApi.start(
      pg.SongFileRequestData(
        mediaStoreId: request.mediaStoreId,
        songId: request.songId,
        title: request.title,
        nameWithoutExtension: request.nameWithoutExtension,
        treeUri: request.treeUri,
        withEqualizer: request.withEqualizer,
      ),
    ),
  );

  @override
  Future<void> cancel() => _hostApi.cancel();

  @override
  Future<SongFileStatus?> status() async {
    final status = await _hostApi.getStatus();
    return status == null ? null : _statusOf(status);
  }

  @override
  Future<void> closed() => _hostApi.closed();

  @override
  Future<String?> takeInterrupted() => _hostApi.takeInterrupted();

  void dispose() {
    pg.SongFileEvents.setUp(null);
    _statuses.close();
  }

  static Future<T> _withProblems<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (error) {
      if (error.details case final pg.SongFileProblemData problem) {
        throw SongFileException(_problemOf(problem)!, message: error.message);
      }
      rethrow;
    }
  }

  static SongFileStatus _statusOf(pg.SongFileStatusData status) => SongFileStatus(
    songId: status.songId,
    fileName: status.fileName,
    percent: status.percent,
    isRunning: status.isRunning,
    problem: _problemOf(status.problem),
    savedMediaStoreId: status.savedMediaStoreId,
    savedBytes: status.savedBytes,
    folder: switch (status.folder) {
      null => null,
      final folder => exportFolderFromBridge(folder),
    },
    hasEqualizer: status.hasEqualizer,
  );

  static SongFileProblem? _problemOf(pg.SongFileProblemData? problem) => switch (problem) {
    null => null,
    pg.SongFileProblemData.nameTaken => SongFileProblem.nameTaken,
    pg.SongFileProblemData.noSpace => SongFileProblem.noSpace,
    pg.SongFileProblemData.folderUnavailable => SongFileProblem.folderUnavailable,
    pg.SongFileProblemData.songUnreadable => SongFileProblem.songUnreadable,
    pg.SongFileProblemData.notSupported => SongFileProblem.notSupported,
    pg.SongFileProblemData.tooLarge => SongFileProblem.tooLarge,
    pg.SongFileProblemData.writeFailed => SongFileProblem.writeFailed,
  };
}
