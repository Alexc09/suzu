import 'dart:async';

import 'song_zip_service.dart';

/// In-memory [SongZipService] for tests. A save waits for [finish] or [fail], unless
/// [finishesAtOnce].
class FakeSongZipService implements SongZipService {
  FakeSongZipService({this.sizes = const {}, this.hasDownload = true, this.finishesAtOnce = true});

  /// File sizes by MediaStore id; an id that is not here can't be read.
  Map<int, int> sizes;
  bool hasDownload;
  bool finishesAtOnce;

  /// What [takeInterrupted] returns, once.
  String? interrupted;

  final List<({String zipName, String playlistText, List<SongZipEntry> songs, String? treeUri})>
  saves = [];
  int cancelCount = 0;

  void Function(int copiedBytes)? _onProgress;
  Completer<String>? _running;

  void progress(int copiedBytes) => _onProgress!(copiedBytes);
  void finish() => _running!.complete(saves.last.zipName);
  void fail(SongZipException error) => _running!.completeError(error);

  @override
  Future<bool> canSaveToDownload() async => hasDownload;

  @override
  Future<List<int?>> songFileSizes(List<int> mediaStoreIds) async => [
    for (final id in mediaStoreIds) sizes[id],
  ];

  @override
  Future<String> save({
    required String zipName,
    required String playlistFileName,
    required String playlistText,
    required List<SongZipEntry> songs,
    required void Function(int copiedBytes) onProgress,
    String? treeUri,
  }) {
    saves.add((zipName: zipName, playlistText: playlistText, songs: songs, treeUri: treeUri));
    _onProgress = onProgress;
    final running = _running = Completer<String>();
    if (finishesAtOnce) finish();
    return running.future;
  }

  @override
  Future<void> cancel() async {
    cancelCount++;
    final running = _running;
    if (running != null && !running.isCompleted) {
      fail(const SongZipException(SongZipFailure.cancelled));
    }
  }

  @override
  Future<String?> takeInterrupted() async {
    final name = interrupted;
    interrupted = null;
    return name;
  }
}
