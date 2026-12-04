import 'package:flutter/foundation.dart';

import '../../data/database/app_database.dart';
import '../../data/repositories/library_repository.dart';

/// A song as the playlist screens show it.
@immutable
class PlaylistSongItem {
  const PlaylistSongItem({
    required this.songId,
    required this.title,
    required this.artist,
    required this.durationMs,
  });

  factory PlaylistSongItem.fromSong(Song song) => PlaylistSongItem(
    songId: song.id,
    title: song.title,
    artist: song.artist,
    durationMs: song.durationMs,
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
/// appears (a playlist may hold a song twice); ids with no song row are skipped.
Future<List<PlaylistSongItem>> loadSongsInOrder(
  LibraryRepository library,
  List<int> orderedIds,
) async {
  if (orderedIds.isEmpty) return const [];
  final songs = await library.songsByIds(orderedIds.toSet());
  final byId = {
    for (final song in songs) song.id: PlaylistSongItem.fromSong(song),
  };
  return [for (final id in orderedIds) ?byId[id]];
}

/// Total length of [songs], for "12 songs · 48 min".
Duration totalDuration(List<PlaylistSongItem> songs) =>
    Duration(milliseconds: songs.fold(0, (sum, song) => sum + song.durationMs));
