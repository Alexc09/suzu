import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/save_quietly.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/logic/song_filter.dart';
import 'package:music_player/data/logic/song_sort.dart';
import 'package:music_player/data/settings/library_sort_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/shared/song_lists/library_tags.dart';
import 'package:music_player/shared/song_lists/song_filter_scope.dart';

import 'library_providers.dart';

/// The Songs tab's sort choice, kept across restarts in [LibrarySortStore].
/// It starts at the default and switches to the saved choice once that is
/// read, unless the user picked a sort first.
class SongSortNotifier extends Notifier<SongSortChoice> {
  bool _isPicked = false;

  @override
  SongSortChoice build() {
    _isPicked = false;
    _loadSaved();
    return const SongSortChoice.initial();
  }

  LibrarySortStore get _store => ref.read(librarySortStoreProvider);

  Future<void> _loadSaved() async {
    final saved = await _store.read();
    if (saved == null || _isPicked || !ref.mounted) return;
    final choice = SongSortChoice.fromSaved(saved.sortKeyName, isDescending: saved.isDescending);
    // Saved by another version: keep the default.
    if (choice == null || !SongSortKey.withoutMyOrder.contains(choice.key)) return;
    state = choice;
  }

  void pick(SongSortChoice choice) {
    _isPicked = true;
    state = choice;
    final saved = SavedSongSort(sortKeyName: choice.key.name, isDescending: choice.isDescending);
    unawaited(saveQuietly('the order of the songs', () => _store.save(saved)));
  }
}

final songSortProvider = NotifierProvider<SongSortNotifier, SongSortChoice>(SongSortNotifier.new);

/// Not saved: the picks reset when the app closes.
final songFilterProvider = NotifierProvider<SongFilterNotifier, FilterSelection>(
  SongFilterNotifier.new,
);

final librarySongFilterScope = SongFilterScope(
  songs: librarySongsProvider,
  filter: songFilterProvider,
);

/// What the Songs tab shows.
@immutable
class SongsTabView {
  const SongsTabView({
    required this.entries,
    required this.songIdsInOrder,
    required this.totalSongCount,
    required this.isFilterActive,
  });

  /// Songs with group headers, in the chosen order.
  final List<SongListEntry> entries;

  /// The shown songs' ids in list order: the queue when a row is tapped.
  final List<int> songIdsInOrder;
  final int totalSongCount;

  /// Filters are on and apply (all but the rating and the chord progression need AI features on and analysis started).
  final bool isFilterActive;

  int get shownSongCount => songIdsInOrder.length;
}

/// The Songs tab: filter, then sort in the background.
final songsTabProvider = FutureProvider<SongsTabView>((ref) async {
  final songs = await ref.watch(librarySongsProvider.future);
  final sort = ref.watch(songSortProvider);
  var selection = ref.watch(songFilterProvider);

  var tagsBySongId = const <int, SongFacts>{};
  if (selection.needsTags) {
    if (ref.watch(aiEnabledProvider)) {
      tagsBySongId = (await ref.watch(libraryTagsProvider.future)).filterTags;
    }
    if (tagsBySongId.isEmpty) selection = selection.withoutTags;
  }
  final starsBySongId = selection.minStars == null
      ? const <int, int>{}
      : await ref.watch(songRatingsProvider.future);
  final progressionsBySongId = selection.progressions.isEmpty
      ? const <int, Set<String>>{}
      : (await ref.watch(libraryProgressionsProvider.future)).namesBySongId;
  final isFilterActive = !selection.isEmpty;
  final shown = isFilterActive
      ? [
          for (final song in songs)
            if (passesFilter(
              song,
              tagsBySongId[song.id],
              starsBySongId[song.id],
              selection,
              progressions: progressionsBySongId[song.id],
            ))
              song,
        ]
      : songs;
  final entries = await sortSongsOffFrame(shown, sort);
  return SongsTabView(
    entries: entries,
    songIdsInOrder: [
      for (final entry in entries)
        if (entry is SongEntry) entry.song.id,
    ],
    totalSongCount: songs.length,
    isFilterActive: isFilterActive,
  );
});
