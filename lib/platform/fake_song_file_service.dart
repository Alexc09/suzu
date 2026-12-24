import 'dart:async';

import 'models.dart';
import 'song_file_service.dart';

/// In-memory [SongFileService] for tests. A save waits for [progress], [finish] or [fail].
class FakeSongFileService implements SongFileService {
  FakeSongFileService({
    this.planNow = const SongFilePlan(
      extension: 'mp3',
      kbps: 320,
      expectedBytes: 10000000,
      neededBytes: 20000000,
      freeBytes: 1000000000,
    ),
    Map<String?, List<String>>? files,
  }) : files = files ?? {};

  SongFilePlan planNow;

  /// Plans of folders where it is not [planNow], by tree URI (null is Music/Suzu).
  final Map<String?, SongFilePlan> plans = {};

  /// File names by tree URI (null is Music/Suzu).
  final Map<String?, List<String>> files;

  /// The folders of the picker, by tree URI; a status names them.
  final Map<String, ExportFolder> folders = {};

  /// Folders that can't be read, by tree URI.
  final Set<String?> goneFolders = {};

  /// Let [namesIn] of a folder wait until its completer is done.
  final Map<String?, Completer<void>> holdNames = {};

  /// Lets [status] answer late.
  Completer<void>? holdStatus;

  /// Lets [start] answer late.
  Completer<void>? holdStart;

  /// What the next [start] throws.
  Object? startError;

  /// How the last save ended, until [closed] or the next save.
  SongFileStatus? keptEnd;
  bool _isEndTold = true;

  /// What [takeInterrupted] returns, once.
  String? interrupted;

  /// The save that is running, or null.
  SongFileStatus? running;

  final List<SongFileRequest> starts = [];
  int cancelCount = 0;
  int closedCount = 0;

  final StreamController<SongFileStatus> _statuses = StreamController.broadcast(sync: true);

  void progress(int? percent) => _send(_statusOf(running!, percent: percent, isRunning: true));

  void finish({int savedBytes = 9000000, int? savedMediaStoreId = 900}) => _send(
    _statusOf(running!, percent: 100, savedBytes: savedBytes, savedMediaStoreId: savedMediaStoreId),
  );

  void fail(SongFileProblem problem) => _send(_statusOf(running!, problem: problem));

  void _send(SongFileStatus status) {
    running = status.isRunning ? status : null;
    keptEnd = status.isRunning ? null : status;
    _isEndTold = true;
    _statuses.add(status);
  }

  /// A save ends while the app is closed.
  void endWhileClosed(SongFileStatus end) {
    running = null;
    keptEnd = end;
    openAgain();
  }

  /// The app's screen was closed and is opened again: [status] tells an end that nobody has [closed].
  void openAgain() {
    final end = keptEnd;
    _isEndTold = end == null || (!end.isSaved && end.problem == null);
  }

  static SongFileStatus _statusOf(
    SongFileStatus from, {
    int? percent,
    bool isRunning = false,
    SongFileProblem? problem,
    int? savedBytes,
    int? savedMediaStoreId,
  }) => SongFileStatus(
    songId: from.songId,
    fileName: from.fileName,
    percent: percent,
    isRunning: isRunning,
    problem: problem,
    savedBytes: savedBytes,
    savedMediaStoreId: savedMediaStoreId,
    folder: from.folder,
    hasEqualizer: from.hasEqualizer,
  );

  SongFilePlan _planOf(String? treeUri) => plans[treeUri] ?? planNow;

  @override
  Future<SongFilePlan> plan(int mediaStoreId, {String? treeUri}) async => _planOf(treeUri);

  @override
  Future<List<String>> namesIn({String? treeUri}) async {
    await holdNames[treeUri]?.future;
    if (goneFolders.contains(treeUri)) {
      throw const SongFileException(SongFileProblem.folderUnavailable);
    }
    return [...?files[treeUri]];
  }

  @override
  Future<bool> start(SongFileRequest request) async {
    await holdStart?.future;
    if (startError case final error?) {
      startError = null;
      throw error;
    }
    if (running != null) return false;
    starts.add(request);
    keptEnd = null;
    running = SongFileStatus(
      songId: request.songId,
      fileName: '${request.nameWithoutExtension}.${_planOf(request.treeUri).extension}',
      percent: 0,
      isRunning: true,
      folder: switch (request.treeUri) {
        null => null,
        final treeUri => folders[treeUri] ?? ExportFolder(treeUri: treeUri, label: treeUri),
      },
      hasEqualizer: request.withEqualizer,
    );
    return true;
  }

  @override
  Future<void> cancel() async {
    cancelCount++;
    if (running case final save?) _send(_statusOf(save));
  }

  @override
  Future<SongFileStatus?> status() async {
    if (keptEnd case final end? when !_isEndTold) _send(end);
    final now = running;
    await holdStatus?.future;
    return now;
  }

  @override
  Stream<SongFileStatus> get statuses => _statuses.stream;

  @override
  Future<void> closed() async {
    closedCount++;
    if (running == null) keptEnd = null;
  }

  @override
  Future<String?> takeInterrupted() async {
    final name = interrupted;
    interrupted = null;
    return name;
  }

  Future<void> dispose() => _statuses.close();
}
