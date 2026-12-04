import 'package:music_player/platform/models.dart';

/// A made-up song file on the phone at `/storage/emulated/0/<folder><name>`.
SongRecord songRecord(
  int mediaStoreId, {
  String folder = 'Music/',
  String? fileName,
}) {
  final name = fileName ?? 'Song $mediaStoreId.mp3';
  return SongRecord(
    mediaStoreId: mediaStoreId,
    path: '/storage/emulated/0/$folder$name',
    relativePath: folder,
    fileName: name,
    title: 'Made-up song $mediaStoreId',
    artist: 'Test Artist',
    album: 'Test Album',
    albumArtist: 'Test Artist',
    albumId: 7,
    durationMs: 180000,
    sizeBytes: 3000000,
    mimeType: 'audio/mpeg',
    dateAddedSec: 1700000000,
    dateModifiedSec: 1700000000,
  );
}

const String musicRoot = '/storage/emulated/0/Music';
