import 'package:flutter/services.dart';

import 'bridge/bridge.g.dart' as pg;
import 'bridge/bridge_converters.dart';
import 'library_service.dart';
import 'models.dart';

/// [LibraryService] backed by the Kotlin MediaStore code.
class PigeonLibraryService implements LibraryService {
  PigeonLibraryService({pg.LibraryHostApi? hostApi})
    : _hostApi = hostApi ?? pg.LibraryHostApi();

  final pg.LibraryHostApi _hostApi;

  @override
  Future<bool> hasAudioPermission() => _hostApi.hasAudioPermission();

  @override
  Future<bool> requestAudioPermission() => _hostApi.requestAudioPermission();

  @override
  Future<bool> isAudioPermissionBlocked() => _hostApi.isAudioPermissionBlocked();

  @override
  Future<bool> requestNotificationPermission() => _hostApi.requestNotificationPermission();

  @override
  Future<List<MusicFolder>> listMusicFolders() => _withPermission(
    () async =>
        (await _hostApi.listMusicFolders()).map(musicFolderFromBridge).toList(),
  );

  @override
  Future<List<SongRecord>> scanSongs(List<String> folderPaths) =>
      _withPermission(
        () async => (await _hostApi.scanSongs(
          folderPaths,
        )).map(songRecordFromBridge).toList(),
      );

  @override
  Future<String?> pickMusicPlace() async {
    try {
      return await _hostApi.pickMusicPlace();
    } on PlatformException catch (error) {
      if (error.code == MusicPlaceNotSupportedException.platformCode) {
        throw const MusicPlaceNotSupportedException();
      }
      rethrow;
    }
  }

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) =>
      _withPermission(() => _hostApi.loadArtwork(mediaStoreId, sizePx));

  @override
  Future<void> coversChanged(List<int> mediaStoreIds) => _hostApi.coversChanged(mediaStoreIds);

  Future<T> _withPermission<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (error) {
      if (error.code == AudioPermissionDeniedException.platformCode) {
        throw const AudioPermissionDeniedException();
      }
      rethrow;
    }
  }
}
