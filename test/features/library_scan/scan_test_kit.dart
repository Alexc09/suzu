import 'dart:typed_data';

import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/models.dart';

/// A made-up song file on the phone at `/storage/emulated/0/<folder><name>`.
SongRecord songRecord(
  int mediaStoreId, {
  String folder = 'Music/',
  String? fileName,
  int albumId = 7,
  int sizeBytes = 3000000,
  int dateModifiedSec = 1700000000,
  String? title,
}) {
  final name = fileName ?? 'Song $mediaStoreId.mp3';
  return SongRecord(
    mediaStoreId: mediaStoreId,
    path: '/storage/emulated/0/$folder$name',
    relativePath: folder,
    fileName: name,
    title: title ?? 'Made-up song $mediaStoreId',
    artist: 'Test Artist',
    album: 'Test Album',
    albumArtist: 'Test Artist',
    albumId: albumId,
    durationMs: 180000,
    sizeBytes: sizeBytes,
    mimeType: 'audio/mpeg',
    dateAddedSec: 1700000000,
    dateModifiedSec: dateModifiedSec,
  );
}

const String musicRoot = '/storage/emulated/0/Music';

/// Song files and covers that change while the app is open.
class ChangingLibraryService extends FakeLibraryService {
  ChangingLibraryService({required this.songs, required this.covers})
    : super(isPermissionGranted: true);

  List<SongRecord> songs;

  /// By MediaStore id, as the files have them now.
  final Map<int, Uint8List> covers;

  /// The songs whose cover was asked for, in order.
  final List<int> loadedCovers = [];

  @override
  Future<List<MusicFolder>> listMusicFolders() =>
      FakeLibraryService(songs: songs, isPermissionGranted: true).listMusicFolders();

  @override
  Future<List<SongRecord>> scanSongs(List<String> folderPaths) =>
      FakeLibraryService(songs: songs, isPermissionGranted: true).scanSongs(folderPaths);

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) async {
    loadedCovers.add(mediaStoreId);
    return covers[mediaStoreId];
  }
}
