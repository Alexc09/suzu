import '../../core/format/artist_name.dart';
import '../../data/database/app_database.dart';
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

/// One queue item per id, in order. A queued song whose row is gone from the database can't
/// be rebuilt, so it is left out.
List<QueueItem> queueItemsInOrder(List<int> songIds, List<Song> rows) => [
  for (final song in songsInOrder(songIds, rows)) queueItemForSong(song),
];
