import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/chords/library_progressions_repository.dart';
import '../../data/logic/entry_order.dart';
import '../../data/logic/song_filter.dart';
import '../../data/logic/song_sort.dart';
import '../../data/providers.dart';
import '../../shared/song_lists/library_tags.dart';
import '../../shared/song_lists/song_filter_scope.dart';
import '../../shared/song_lists/sort_sheet.dart';
import 'order/playlist_order.dart';
import '../../shared/song_lists/playlist_length.dart';
import 'playlist_view_model.dart';
import 'smart/smart_playlist_data.dart';

/// Names one playlist. Normal and smart playlists have ids of their own, so an id alone is not
/// enough.
typedef PlaylistKey = ({bool isSmart, int id});

/// Every song of a playlist, whatever is picked: in the user's order, or by title for a smart one.
final playlistSongsProvider = Provider.autoDispose
    .family<AsyncValue<List<LibrarySong>>, PlaylistKey>((ref, playlist) {
      if (playlist.isSmart) {
        return ref
            .watch(smartPageDataProvider(playlist.id))
            .whenData((data) => data?.songs ?? const []);
      }
      final (isLoading, error, songs) = ref.watch(
        playlistViewModelProvider(
          playlist.id,
        ).select((state) => (state.isLoading, state.loadError, state.songs)),
      );
      if (error != null) return AsyncError(error, StackTrace.empty);
      return isLoading ? const AsyncLoading() : AsyncData(songs);
    });

/// How a playlist's page is sorted, remembered per playlist. It follows the saved sort until the
/// user picks one: what the database reports after that may be older than the last pick.
class PlaylistSortNotifier extends Notifier<SongSortChoice> {
  PlaylistSortNotifier(this.playlist);

  final PlaylistKey playlist;
  bool _isPicked = false;

  @override
  SongSortChoice build() {
    _isPicked = false;
    final saved = playlist.isSmart
        ? smartPageDataProvider(playlist.id).select((data) => data.value?.playlist.playlist.sort)
        : playlistViewModelProvider(playlist.id).select((state) => state.savedSort);
    ref.listen(saved, (_, sort) {
      if (!_isPicked) state = _usable(sort);
    });
    return _usable(ref.read(saved));
  }

  /// [saved], or the order the playlist starts in. A smart playlist has no order of its own.
  SongSortChoice _usable(SongSortChoice? saved) {
    if (!playlist.isSmart) return saved ?? const SongSortChoice.myOrder();
    return saved == null || saved.key == SongSortKey.myOrder
        ? const SongSortChoice.initial()
        : saved;
  }

  Future<void> pick(SongSortChoice choice) {
    _isPicked = true;
    state = choice;
    return playlist.isSmart
        ? ref.read(smartPlaylistRepositoryProvider).saveSort(playlist.id, choice)
        : ref.read(playlistRepositoryProvider).saveSort(playlist.id, choice);
  }
}

final playlistSortProvider = NotifierProvider.autoDispose
    .family<PlaylistSortNotifier, SongSortChoice, PlaylistKey>(PlaylistSortNotifier.new);

/// Not saved: it ends when the user leaves the playlist.
final playlistFilterProvider = NotifierProvider.autoDispose
    .family<SongFilterNotifier, FilterSelection, PlaylistKey>((_) => SongFilterNotifier());

SongFilterScope playlistFilterScope(PlaylistKey playlist) => SongFilterScope(
  songs: playlistSongsProvider(playlist),
  filter: playlistFilterProvider(playlist),
  hasNameAndDate: true,
);

SongSortScope playlistSortScope(WidgetRef ref, PlaylistKey playlist) => SongSortScope(
  songs: playlistSongsProvider(playlist),
  choice: playlistSortProvider(playlist),
  onChanged: ref.read(playlistSortProvider(playlist).notifier).pick,
  keys: playlist.isSmart ? SongSortKey.withoutMyOrder : SongSortKey.values,
);

/// What a playlist's page shows: the songs that pass its filter, in its sort. Play, Shuffle,
/// Select songs and a tapped song use them.
@immutable
class ShownSongs {
  const ShownSongs({
    required this.entries,
    required this.songIds,
    required this.duration,
    required this.isFilterActive,
    required this._placesInPlaylist,
    this._entryIds,
  });

  /// Songs with the month or year headers of the date sorts.
  final List<SongListEntry> entries;

  /// The songs of [entries], in their order.
  final List<int> songIds;
  final Duration duration;
  final bool isFilterActive;

  /// For each song that was sorted, its place in the whole playlist; null when it is the same.
  final List<int>? _placesInPlaylist;

  /// The entry of each song of the whole playlist; null for a smart playlist.
  final List<int>? _entryIds;

  /// The place of [entry] in `PlaylistState.songs`. A playlist may hold a song twice, so its id
  /// does not tell.
  int placeInPlaylist(SongEntry entry) =>
      _placesInPlaylist?[entry.sourceIndex] ?? entry.sourceIndex;

  /// The playlist has an order to change, also when a filter leaves one song of it.
  bool get hasOrder => (_entryIds?.length ?? 0) > 1;

  /// The playlist's entry behind [entry]; null in a smart playlist, which has none.
  int? entryIdOf(SongEntry entry) => _entryIds?[placeInPlaylist(entry)];

  /// The place among [songIds] of the playlist's entry [entryId]; null when it does not show.
  int? placeOfEntry(int entryId) {
    for (final entry in entries) {
      if (entry is SongEntry && entryIdOf(entry) == entryId) return entry.indexInSongs;
    }
    return null;
  }
}

/// Null until the playlist is loaded (and, for a long one, sorted the first time).
final shownSongsProvider = FutureProvider.autoDispose.family<ShownSongs?, PlaylistKey>((
  ref,
  playlist,
) {
  final songs = ref.watch(playlistSongsProvider(playlist)).value;
  final sort = ref.watch(playlistSortProvider(playlist));
  final selection = activeFilterOf(ref.watch, playlistFilterProvider(playlist));
  final entryIds = playlist.isSmart
      ? null
      : ref.watch(playlistViewModelProvider(playlist.id).select((state) => state.entryIds));
  final movedOrder = playlist.isSmart
      ? null
      : ref.watch(playlistOrderProvider(playlist.id).select((order) => order.entryIds));
  if (songs == null) return null;

  List<int>? places;
  if (movedOrder != null && sort.key == SongSortKey.myOrder && selection.isEmpty) {
    final placeOfEntry = {for (final (place, id) in entryIds!.indexed) id: place};
    places = [for (final id in withOrder(entryIds, movedOrder)) placeOfEntry[id]!];
  }
  if (!selection.isEmpty) {
    final tags = selection.needsTags ? ref.watch(libraryTagsProvider).value?.filterTags : null;
    final stars = selection.minStars == null ? null : ref.watch(songRatingsProvider).value;
    final progressions = selection.progressions.isEmpty
        ? null
        : ref.watch(libraryProgressionsProvider).value?.namesBySongId;
    places = [
      for (final (place, song) in songs.indexed)
        if (passesFilter(
          song,
          tags?[song.id],
          stars?[song.id],
          selection,
          progressions: progressions?[song.id],
        ))
          place,
    ];
  }
  final passing = places == null ? songs : [for (final place in places) songs[place]];

  ShownSongs shown(List<SongListEntry> entries) => ShownSongs(
    entries: entries,
    songIds: [
      for (final entry in entries)
        if (entry is SongEntry) entry.song.id,
    ],
    duration: totalDuration(passing),
    isFilterActive: !selection.isEmpty,
    placesInPlaylist: places,
    entryIds: entryIds,
  );
  // Without a Future for a short list, so the page never shows a frame without its songs.
  final sorted = sortSongsOffFrame(passing, sort, headers: SongGroupHeaders.datesOnly);
  return sorted is Future<List<SongListEntry>> ? sorted.then(shown) : shown(sorted);
});
