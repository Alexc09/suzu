import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/library_song.dart';

import 'library_groups.dart';

/// Every present song with the Library columns, live.
final librarySongsProvider = StreamProvider<List<LibrarySong>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchLibrarySongs(),
);

/// Present songs by id, for album, artist and folder pages.
final librarySongsByIdProvider = Provider<AsyncValue<Map<int, LibrarySong>>>(
  (ref) => ref.watch(librarySongsProvider).whenData((songs) => {for (final s in songs) s.id: s}),
);

/// Albums, artists and folders, grouped in the background.
@immutable
class LibraryGroups {
  const LibraryGroups({required this.albums, required this.artists, required this.folders});
  final List<SongGroup> albums;
  final List<SongGroup> artists;
  final List<SongGroup> folders;
}

final libraryGroupsProvider = FutureProvider<LibraryGroups>((ref) async {
  final songs = await ref.watch(librarySongsProvider.future);
  return compute(_groupAll, songs);
});

LibraryGroups _groupAll(List<LibrarySong> songs) => LibraryGroups(
  albums: groupAlbums(songs),
  artists: groupArtists(songs),
  folders: groupFolders(songs),
);
