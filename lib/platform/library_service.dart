import 'dart:typed_data';

import 'models.dart';

/// The phone's music library: permission, folders, songs and covers.
///
/// Calls other than the permission ones throw [AudioPermissionDeniedException]
/// when the audio permission is not granted.
abstract interface class LibraryService {
  Future<bool> hasAudioPermission();

  /// Shows the system dialog when needed (also asks for notifications on
  /// Android 13+). Returns whether the audio permission is granted.
  Future<bool> requestAudioPermission();

  /// Every folder that directly holds audio, sorted by path.
  Future<List<MusicFolder>> listMusicFolders();

  /// Songs in the picked folders and their subfolders. [folderPaths] are
  /// [MusicFolder.path] values; an empty list finds nothing.
  Future<List<SongRecord>> scanSongs(List<String> folderPaths);

  /// The cover as JPEG bytes, longer side at most [sizePx]; null when the song
  /// has no cover.
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx);
}
