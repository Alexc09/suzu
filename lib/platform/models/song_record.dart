import 'package:flutter/foundation.dart';

/// One song as Android's MediaStore describes it.
@immutable
class SongRecord {
  const SongRecord({
    required this.mediaStoreId,
    required this.path,
    required this.relativePath,
    required this.fileName,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArtist,
    required this.albumId,
    this.genre,
    this.trackNumber,
    this.year,
    required this.durationMs,
    this.hasNoLength = false,
    required this.sizeBytes,
    required this.mimeType,
    required this.dateAddedSec,
    required this.dateModifiedSec,
  });

  final int mediaStoreId;

  /// Absolute file path.
  final String path;

  /// Folder from the storage root with a trailing slash, e.g. `Music/K-Pop/`.
  final String relativePath;
  final String fileName;
  final String title;

  /// Empty when the file has no artist tag.
  final String artist;

  /// Empty when the file has no album tag.
  final String album;

  /// Empty when the file has no album artist tag.
  final String albumArtist;
  final int albumId;
  final String? genre;
  final int? trackNumber;
  final int? year;
  final int durationMs;

  /// Android has read the file and found no length in it (a fragmented M4A without an index). False
  /// with a length of 0: Android has not read the file yet, so its tags say nothing either.
  final bool hasNoLength;
  final int sizeBytes;
  final String mimeType;
  final int dateAddedSec;
  final int dateModifiedSec;

  @override
  bool operator ==(Object other) =>
      other is SongRecord &&
      other.mediaStoreId == mediaStoreId &&
      other.path == path &&
      other.relativePath == relativePath &&
      other.fileName == fileName &&
      other.title == title &&
      other.artist == artist &&
      other.album == album &&
      other.albumArtist == albumArtist &&
      other.albumId == albumId &&
      other.genre == genre &&
      other.trackNumber == trackNumber &&
      other.year == year &&
      other.durationMs == durationMs &&
      other.hasNoLength == hasNoLength &&
      other.sizeBytes == sizeBytes &&
      other.mimeType == mimeType &&
      other.dateAddedSec == dateAddedSec &&
      other.dateModifiedSec == dateModifiedSec;

  @override
  int get hashCode => Object.hash(
    mediaStoreId,
    path,
    relativePath,
    fileName,
    title,
    artist,
    album,
    albumArtist,
    albumId,
    genre,
    trackNumber,
    year,
    durationMs,
    hasNoLength,
    sizeBytes,
    mimeType,
    dateAddedSec,
    dateModifiedSec,
  );

  @override
  String toString() => 'SongRecord($mediaStoreId, $relativePath$fileName)';
}
