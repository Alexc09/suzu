import '../database/app_database.dart';
import 'lyrics_models.dart';

/// The lyrics view of a library [song].
LyricsTrack lyricsTrackOf(Song song) => LyricsTrack(
  songId: song.id,
  mediaStoreId: song.mediaStoreId,
  path: song.path,
  title: song.title,
  artist: song.artist,
  album: song.album,
  durationMs: song.durationMs,
);
