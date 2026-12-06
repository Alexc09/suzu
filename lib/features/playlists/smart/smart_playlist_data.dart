import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../data/queries/library_song.dart';
import '../../../data/smart_playlist_providers.dart';
import '../playlist_song.dart';

/// Every present song by id, live: smart playlists' song rows and the covers on the Playlists
/// tab (one query for the whole list, not one per row).
final presentSongsByIdProvider = StreamProvider.autoDispose<Map<int, LibrarySong>>(
  (ref) => ref
      .watch(libraryRepositoryProvider)
      .watchLibrarySongs()
      .map((songs) => {for (final song in songs) song.id: song}),
);

/// A smart playlist's page: the playlist, whether its count is "so far", and its songs as rows.
typedef SmartPageData = ({SmartPlaylistSongs playlist, List<PlaylistSongItem> songs});

/// One smart playlist with its songs as rows (by title); null once it is deleted.
final smartPageDataProvider = FutureProvider.autoDispose.family<SmartPageData?, int>((
  ref,
  id,
) async {
  final playlist = await ref.watch(smartPlaylistSongsByIdProvider(id).future);
  if (playlist == null) return null;
  final songsById = await ref.watch(presentSongsByIdProvider.future);
  return (
    playlist: playlist,
    songs: [
      for (final songId in playlist.songIds)
        if (songsById[songId] case final song?) PlaylistSongItem.fromSong(song),
    ],
  );
});
