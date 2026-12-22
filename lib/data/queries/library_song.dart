import 'package:flutter/foundation.dart';

/// The columns a song list row needs. Paths, sizes and other columns stay in
/// the database, so 10,000 songs stay light in memory.
@immutable
class LibrarySong {
  const LibrarySong({
    required this.id,
    required this.mediaStoreId,
    required this.title,
    required this.artist,
    required this.album,
    required this.relativePath,
    required this.durationMs,
    required this.dateAddedSec,
    this.year,
    this.trackNumber,
  });

  final int id;
  final int mediaStoreId;
  final String title;

  /// Empty when unknown.
  final String artist;

  /// As tagged; may be empty or a junk value.
  final String album;

  /// The song's folder from the storage root, e.g. `Music/K-Pop/`.
  final String relativePath;
  final int durationMs;
  final int dateAddedSec;
  final int? year;

  /// Disc × 1000 + track (`track_number.dart`).
  final int? trackNumber;

  @override
  bool operator ==(Object other) =>
      other is LibrarySong &&
      other.id == id &&
      other.mediaStoreId == mediaStoreId &&
      other.title == title &&
      other.artist == artist &&
      other.album == album &&
      other.relativePath == relativePath &&
      other.durationMs == durationMs &&
      other.dateAddedSec == dateAddedSec &&
      other.year == year &&
      other.trackNumber == trackNumber;

  @override
  int get hashCode => Object.hash(
    id,
    mediaStoreId,
    title,
    artist,
    album,
    relativePath,
    durationMs,
    dateAddedSec,
    year,
    trackNumber,
  );

  @override
  String toString() => 'LibrarySong($id, $title)';
}

/// A song's file: its path from the storage root (`Music/K-Pop/song.mp3`) and when it last changed.
typedef SongFile = ({String path, int modifiedSec});
