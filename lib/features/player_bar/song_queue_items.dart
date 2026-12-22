import '../../core/format/artist_name.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/library_repository.dart';
import '../../platform/models.dart';

/// The queue item for a song row from the database. Goes through [QueueItem.fromSong] so the
/// content URI is built in one place. A "no artist" tag ("Unknown Artist", `<unknown>`) goes as
/// no artist, so the media notification shows the app's "Unknown artist" (R2-F09).
QueueItem queueItemForSong(Song song) => QueueItem.fromSong(
  songId: song.id,
  song: SongRecord(
    mediaStoreId: song.mediaStoreId,
    path: song.path,
    relativePath: song.relativePath,
    fileName: song.fileName,
    title: song.title,
    artist: isUnknownArtist(song.artist) ? '' : song.artist,
    album: song.album,
    albumArtist: song.albumArtist,
    albumId: song.albumId,
    genre: song.genre,
    trackNumber: song.trackNumber,
    year: song.year,
    durationMs: song.durationMs,
    sizeBytes: song.sizeBytes,
    mimeType: song.mimeType,
    dateAddedSec: song.dateAddedSec,
    dateModifiedSec: song.dateModifiedSec,
  ),
);

/// [songIds] as database rows in the same order; ids with no row are left out.
List<Song> songsInOrder(List<int> songIds, List<Song> rows) {
  final byId = {for (final song in rows) song.id: song};
  return [for (final id in songIds) ?byId[id]];
}

/// The rows of [songIds] that may go into a queue: a song that is gone or was deleted from the phone
/// keeps its row, but can't be played. A file opened from another app can.
Future<List<Song>> playableSongs(LibraryRepository library, Iterable<int> songIds) async => [
  for (final song in await library.songsByIds(songIds))
    if (!song.isMissing) song,
];

/// One queue item per id, in order. A queued song whose row is gone from the database can't
/// be rebuilt, so it is left out.
List<QueueItem> queueItemsInOrder(List<int> songIds, List<Song> rows) => [
  for (final song in songsInOrder(songIds, rows)) queueItemForSong(song),
];
