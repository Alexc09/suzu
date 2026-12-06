import 'package:flutter/foundation.dart';

import '../../data/queries/library_song.dart';
import '../../data/repositories/library_repository.dart';
import '../../data/repositories/playlist_repository.dart';

/// A song as the playlist screens show it.
@immutable
class PlaylistSongItem {
  const PlaylistSongItem({
    required this.songId,
    required this.title,
    required this.artist,
    required this.durationMs,
  });

  factory PlaylistSongItem.fromSong(LibrarySong song) => PlaylistSongItem(
    songId: song.id,
    title: song.title,
    artist: song.artist,
    durationMs: song.durationMs,
  );

  factory PlaylistSongItem.fromEntry(PlaylistEntrySong entry) => PlaylistSongItem(
    songId: entry.songId,
    title: entry.title,
    artist: entry.artist,
    durationMs: entry.durationMs,
  );

  final int songId;
  final String title;

  /// Empty when unknown; the row shows "Unknown artist".
  final String artist;
  final int durationMs;

  @override
  bool operator ==(Object other) =>
      other is PlaylistSongItem &&
      other.songId == songId &&
      other.title == title &&
      other.artist == artist &&
      other.durationMs == durationMs;

  @override
  int get hashCode => Object.hash(songId, title, artist, durationMs);
}

/// The songs for [orderedIds] in that order, in one query. A song shows as often as its id
/// appears; missing songs (file gone or deleted from the phone) and ids with no song row are
/// skipped.
Future<List<PlaylistSongItem>> loadSongsInOrder(
  LibraryRepository library,
  List<int> orderedIds,
) async => [
  for (final song in await library.librarySongsByIds(orderedIds)) PlaylistSongItem.fromSong(song),
];

/// Total length of [songs], for "12 songs · 48 min".
Duration totalDuration(List<PlaylistSongItem> songs) =>
    Duration(milliseconds: songs.fold(0, (sum, song) => sum + song.durationMs));
