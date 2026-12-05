import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/library_song.dart';

import 'library_groups.dart';
import 'song_filter.dart';

/// Every present song with the Library columns, live.
final librarySongsProvider = StreamProvider<List<LibrarySong>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchLibrarySongs(),
);

/// Present songs by id, for album, artist and folder pages.
final librarySongsByIdProvider = Provider<AsyncValue<Map<int, LibrarySong>>>(
  (ref) => ref
      .watch(librarySongsProvider)
      .whenData((songs) => {for (final s in songs) s.id: s}),
);

/// Ticks whenever tags or the user's fixes change, so tag-based views reload.
final _tagTablesChangedProvider = StreamProvider<void>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.songAnalysis,
          db.labelFixes,
          db.tagFamilyFixes,
        ]),
      )
      .map((_) {});
});

/// The library's tags after the user's fixes, for the Filter sheet.
@immutable
class LibraryTags {
  const LibraryTags({
    required this.analysedSongCount,
    required this.labels,
    required this.filterTags,
    required this.bpmBounds,
  });

  /// Present songs that have tags. 0 means analysis has not started.
  final int analysedSongCount;
  final LibraryLabels labels;
  final Map<int, SongFacts> filterTags;

  /// The library's lowest and highest tempo; null when no song has one.
  final BpmRange? bpmBounds;
}

final libraryTagsProvider = FutureProvider<LibraryTags>((ref) async {
  ref.watch(_tagTablesChangedProvider);
  final facts = await ref.watch(songFactsRepositoryProvider).libraryFacts();
  final filterTags = facts.factsBySongId;
  return LibraryTags(
    analysedSongCount: filterTags.length,
    labels: facts.labels,
    filterTags: filterTags,
    bpmBounds: bpmBoundsOf(filterTags.values),
  );
});

/// Albums, artists and folders, grouped in the background.
@immutable
class LibraryGroups {
  const LibraryGroups({
    required this.albums,
    required this.artists,
    required this.folders,
  });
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
