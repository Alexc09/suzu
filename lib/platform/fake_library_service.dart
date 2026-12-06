import 'dart:typed_data';

import 'package:collection/collection.dart';

import 'library_service.dart';
import 'models.dart';
import 'music_folder_rules.dart';

/// In-memory [LibraryService] for widget tests and screen work. Filters and
/// counts folders with the same rules as the Kotlin scanner.
class FakeLibraryService implements LibraryService {
  FakeLibraryService({
    List<SongRecord> songs = const [],
    Map<int, Uint8List> artworkByMediaStoreId = const {},
    this.isPermissionGranted = false,
    this.grantsPermissionOnRequest = true,
  }) : _songs = List.unmodifiable(songs),
       _artworkByMediaStoreId = Map.unmodifiable(artworkByMediaStoreId);

  final List<SongRecord> _songs;
  final Map<int, Uint8List> _artworkByMediaStoreId;

  /// Whether the audio permission is granted now.
  bool isPermissionGranted;

  /// What the user picks in the permission dialog.
  bool grantsPermissionOnRequest;

  /// How many times the permission dialog was shown.
  int permissionRequestCount = 0;

  /// How many times the notification dialog was asked for.
  int notificationRequestCount = 0;

  /// The folder lists passed to [scanSongs], in call order.
  final List<List<String>> scannedFolderPaths = [];

  @override
  Future<bool> hasAudioPermission() async => isPermissionGranted;

  @override
  Future<bool> requestAudioPermission() async {
    if (!isPermissionGranted) {
      permissionRequestCount++;
      isPermissionGranted = grantsPermissionOnRequest;
    }
    return isPermissionGranted;
  }

  @override
  Future<bool> requestNotificationPermission() async {
    notificationRequestCount++;
    return true;
  }

  @override
  Future<List<MusicFolder>> listMusicFolders() async {
    _requirePermission();
    final byFolder = groupBy(
      _songs,
      (SongRecord song) => parentFolder(song.path),
    );
    final folders = byFolder.entries
        .map(
          (entry) => MusicFolder(
            path: entry.key,
            relativePath: entry.value.first.relativePath,
            songCount: entry.value.length,
          ),
        )
        .toList();
    folders.sort((a, b) => a.path.compareTo(b.path));
    return folders;
  }

  @override
  Future<List<SongRecord>> scanSongs(List<String> folderPaths) async {
    _requirePermission();
    scannedFolderPaths.add(List.unmodifiable(folderPaths));
    return _songs
        .where((song) => isInPickedFolders(song.path, folderPaths))
        .toList();
  }

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) async {
    _requirePermission();
    if (sizePx <= 0) {
      throw ArgumentError.value(sizePx, 'sizePx', 'must be positive');
    }
    return _artworkByMediaStoreId[mediaStoreId];
  }

  void _requirePermission() {
    if (!isPermissionGranted) throw const AudioPermissionDeniedException();
  }
}
