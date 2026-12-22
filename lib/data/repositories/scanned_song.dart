import '../logic/guessed_length.dart';

/// One song found by a library scan. The app layer maps the platform's
/// `SongRecord` to this, so the data layer does not depend on the bridge.
class ScannedSong {
  const ScannedSong({
    required this.mediaStoreId,
    required this.path,
    required this.relativePath,
    required this.fileName,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArtist,
    required this.albumId,
    required this.durationMs,
    required this.sizeBytes,
    required this.mimeType,
    required this.dateAddedSec,
    required this.dateModifiedSec,
    this.genre,
    this.trackNumber,
    this.year,
    this.hasNoLength = false,
    this.guessedDurationMs,
  });

  final int mediaStoreId;
  final String path;

  /// From the storage root, e.g. `Music/K-Pop/`.
  final String relativePath;
  final String fileName;
  final String title;
  final String artist;
  final String album;
  final String albumArtist;
  final int albumId;
  final String? genre;
  final int? trackNumber;
  final int? year;
  final int durationMs;

  /// Android has read the file and found no length in it (a fragmented M4A without an index). False
  /// with a length of 0: Android has not read the file yet, so its tags say nothing either.
  final bool hasNoLength;

  /// As in the songs table: Android's length, when [durationMs] is a measured one. Set only by the
  /// library sync.
  final int? guessedDurationMs;
  final int sizeBytes;
  final String mimeType;
  final int dateAddedSec;
  final int dateModifiedSec;

  /// This file with its real length. What Android found is kept beside it when that is a guess.
  ScannedSong withLength(int durationMs) => ScannedSong(
    mediaStoreId: mediaStoreId,
    path: path,
    relativePath: relativePath,
    fileName: fileName,
    title: title,
    artist: artist,
    album: album,
    albumArtist: albumArtist,
    albumId: albumId,
    genre: genre,
    trackNumber: trackNumber,
    year: year,
    durationMs: durationMs,
    sizeBytes: sizeBytes,
    mimeType: mimeType,
    dateAddedSec: dateAddedSec,
    dateModifiedSec: dateModifiedSec,
    hasNoLength: hasNoLength,
    guessedDurationMs: guessedLengthOf(androidMs: this.durationMs, decodedMs: durationMs),
  );
}
