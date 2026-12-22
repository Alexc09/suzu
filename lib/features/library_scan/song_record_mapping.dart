import 'package:music_player/data/repositories/scanned_song.dart';
import 'package:music_player/platform/models.dart';

/// The data layer's view of a song the platform scan found (the data layer does not import the
/// bridge models, so the mapping lives here).
ScannedSong scannedSongFromRecord(SongRecord record) => ScannedSong(
  mediaStoreId: record.mediaStoreId,
  path: record.path,
  relativePath: record.relativePath,
  fileName: record.fileName,
  title: record.title,
  artist: record.artist,
  album: record.album,
  albumArtist: record.albumArtist,
  albumId: record.albumId,
  genre: record.genre,
  trackNumber: record.trackNumber,
  year: record.year,
  durationMs: record.durationMs,
  hasNoLength: record.hasNoLength,
  sizeBytes: record.sizeBytes,
  mimeType: record.mimeType,
  dateAddedSec: record.dateAddedSec,
  dateModifiedSec: record.dateModifiedSec,
);
