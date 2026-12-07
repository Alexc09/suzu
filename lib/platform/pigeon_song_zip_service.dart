import 'package:flutter/services.dart';

import 'bridge/bridge.g.dart' as pg;
import 'song_zip_service.dart';

/// [SongZipService] backed by the Kotlin SongZipBridge.
class PigeonSongZipService implements SongZipService, pg.SongZipEvents {
  PigeonSongZipService({pg.SongZipHostApi? hostApi}) : _hostApi = hostApi ?? pg.SongZipHostApi() {
    pg.SongZipEvents.setUp(this);
  }

  final pg.SongZipHostApi _hostApi;
  void Function(int copiedBytes)? _onProgress;

  @override
  void onZipProgress(int copiedBytes) => _onProgress?.call(copiedBytes);

  @override
  Future<bool> canSaveToDownload() => _hostApi.canSaveToDownload();

  @override
  Future<List<int?>> songFileSizes(List<int> mediaStoreIds) =>
      _hostApi.songFileSizes(mediaStoreIds);

  @override
  Future<String> save({
    required String zipName,
    required String playlistFileName,
    required String playlistText,
    required List<SongZipEntry> songs,
    required void Function(int copiedBytes) onProgress,
    String? treeUri,
  }) async {
    _onProgress = onProgress;
    try {
      return await _hostApi.saveZip(
        pg.SongZipRequest(
          zipName: zipName,
          playlistFileName: playlistFileName,
          playlistText: playlistText,
          treeUri: treeUri,
          songs: [
            for (final song in songs)
              pg.ZipSong(mediaStoreId: song.mediaStoreId, nameInZip: song.nameInZip),
          ],
        ),
      );
    } on PlatformException catch (error) {
      final failure = SongZipFailure.values
          .where((failure) => failure.platformCode == error.code)
          .firstOrNull;
      if (failure == null) rethrow;
      throw SongZipException(
        failure,
        songFileName: error.details as String?,
        message: error.message,
      );
    } finally {
      _onProgress = null;
    }
  }

  @override
  Future<void> cancel() => _hostApi.cancelZip();

  @override
  Future<String?> takeInterrupted() => _hostApi.takeInterruptedZip();
}
