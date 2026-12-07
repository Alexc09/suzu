import 'package:flutter/foundation.dart';

/// Why a zip could not be saved. No file is left behind in any case.
enum SongZipFailure {
  cancelled('zip-cancelled'),

  /// The folder is gone, or the app may no longer write there.
  folderUnavailable('zip-folder-unavailable'),
  noSpace('zip-no-space'),

  /// The storage can't hold a file of this size (4 GB on many SD cards).
  tooLarge('zip-too-large'),
  songUnreadable('zip-song-unreadable'),
  writeFailed('zip-write-failed'),
  busy('zip-busy');

  const SongZipFailure(this.platformCode);

  /// The error code the Kotlin side sends (SongZipBridge).
  final String platformCode;
}

class SongZipException implements Exception {
  const SongZipException(this.failure, {this.songFileName, this.message});

  final SongZipFailure failure;

  /// For [SongZipFailure.songUnreadable]: the song's name in the zip.
  final String? songFileName;

  /// Technical detail for logs, not for the screen.
  final String? message;

  @override
  String toString() => 'SongZipException(${failure.name}): $message';
}

@immutable
class SongZipEntry {
  const SongZipEntry({required this.mediaStoreId, required this.nameInZip});

  final int mediaStoreId;

  /// A plain file name; no two in one zip are the same.
  final String nameInZip;
}

/// Writes a playlist file and copies of its songs into one zip. The songs are only read.
abstract interface class SongZipService {
  /// Whether zips can go into Download without asking (Android 10 and newer).
  Future<bool> canSaveToDownload();

  /// The size of each file now; null for one that can't be read.
  Future<List<int?>> songFileSizes(List<int> mediaStoreIds);

  /// Saves into the folder at [treeUri] (from the folder picker), or into Download, and returns
  /// the name the zip got. [onProgress] gets the song bytes copied so far. Throws
  /// [SongZipException].
  Future<String> save({
    required String zipName,
    required String playlistFileName,
    required String playlistText,
    required List<SongZipEntry> songs,
    required void Function(int copiedBytes) onProgress,
    String? treeUri,
  });

  /// Stops [save], which then throws [SongZipFailure.cancelled].
  Future<void> cancel();

  /// The name of a zip that the app's end cut off, once. Its half file is deleted.
  Future<String?> takeInterrupted();
}
