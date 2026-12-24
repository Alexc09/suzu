import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/queries/library_song.dart';

import '../../data/chords/library_progressions_repository.dart';
import '../../shared/song_lists/library_songs.dart';
import 'library_groups.dart';

export '../../shared/song_lists/library_songs.dart';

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

/// The songs on the phone that have the chord progression with this id (`KnownProgression.name`), by title:
/// those that the page "Chord progressions" counts.
final progressionSongIdsProvider = Provider.autoDispose.family<AsyncValue<List<int>>, String>((
  ref,
  id,
) {
  final songsById = ref.watch(librarySongsByIdProvider);
  final library = ref.watch(libraryProgressionsProvider);
  // Reading them again keeps the old ones: the list never blinks.
  if ((songsById.value, library.value) case (final byId?, final progressions?)) {
    return AsyncData(
      titleOrder([for (final songId in progressions.songIdsWith(id)) ?byId[songId]]),
    );
  }
  for (final loaded in [songsById, library]) {
    if (loaded case AsyncError(:final error, :final stackTrace)) {
      return AsyncError(error, stackTrace);
    }
  }
  return const AsyncLoading();
});
