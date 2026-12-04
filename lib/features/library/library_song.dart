import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:music_player/data/database/app_database.dart';

/// The columns a Library list needs for one song. Paths, sizes and other
/// columns stay in the database, so 10,000 songs stay light in memory.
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
  });

  final int id;
  final int mediaStoreId;
  final String title;

  /// Empty when unknown.
  final String artist;

  /// As tagged; may be empty or a junk value (see `library_groups.dart`).
  final String album;

  /// The song's folder from the storage root, e.g. `Music/K-Pop/`.
  final String relativePath;
  final int durationMs;
  final int dateAddedSec;
  final int? year;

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
      other.year == year;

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
  );
}

/// Present songs with only the Library columns, re-emitted when the songs
/// table changes. Order is by id; the Songs tab sorts in the background.
///
/// Lives here until `lib/data/queries/song_queries.dart` gets a slim list
/// query (requested in the screen report).
Stream<List<LibrarySong>> watchLibrarySongs(AppDatabase db) {
  final s = db.songs;
  final query = db.selectOnly(s)
    ..addColumns([
      s.id, s.mediaStoreId, s.title, s.artist, s.album, s.relativePath, //
      s.durationMs, s.dateAddedSec, s.year,
    ])
    ..where(s.isMissing.equals(false))
    ..orderBy([OrderingTerm.asc(s.id)]);
  return query.watch().map(
    (rows) => [
      for (final row in rows)
        LibrarySong(
          id: row.read(s.id)!,
          mediaStoreId: row.read(s.mediaStoreId)!,
          title: row.read(s.title)!,
          artist: row.read(s.artist)!,
          album: row.read(s.album)!,
          relativePath: row.read(s.relativePath)!,
          durationMs: row.read(s.durationMs)!,
          dateAddedSec: row.read(s.dateAddedSec)!,
          year: row.read(s.year),
        ),
    ],
  );
}

/// Mood and tempo of one analysed song, for the Filter sheet.
class SongSoundTags {
  const SongSoundTags({
    required this.songId,
    required this.bpm,
    required this.moodHappy,
    required this.moodSad,
    required this.moodRelaxed,
    required this.moodAggressive,
  });

  final int songId;
  final double? bpm;
  final double moodHappy;
  final double moodSad;
  final double moodRelaxed;
  final double moodAggressive;
}

/// Tempo and mood columns of every analysed song (no embeddings).
Future<List<SongSoundTags>> loadSongSoundTags(AppDatabase db) async {
  final a = db.songAnalysis;
  final query = db.selectOnly(a)
    ..addColumns([
      a.songId, a.bpm, a.moodHappy, a.moodSad, a.moodRelaxed, //
      a.moodAggressive,
    ]);
  return [
    for (final row in await query.get())
      SongSoundTags(
        songId: row.read(a.songId)!,
        bpm: row.read(a.bpm),
        moodHappy: row.read(a.moodHappy)!,
        moodSad: row.read(a.moodSad)!,
        moodRelaxed: row.read(a.moodRelaxed)!,
        moodAggressive: row.read(a.moodAggressive)!,
      ),
  ];
}
