import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/settings/library_sort_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';

import 'library_providers.dart';
import 'song_filter.dart';
import 'song_sort.dart';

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
    final key = SongSortKey.values.asNameMap()[saved.sortKeyName];
    if (key == null) return; // Saved by another version; keep the default.
    state = SongSortChoice(
      key,
      saved.isDescending ? SortDirection.descending : SortDirection.ascending,
    );
  }

  /// Picking a new sort starts in that sort's own direction (spec §6.14).
  void sortBy(SongSortKey key) {
    if (key == state.key) return;
    _pick(SongSortChoice(key, key.defaultDirection));
  }

  void setDirection(SortDirection direction) =>
      _pick(SongSortChoice(state.key, direction));

  void _pick(SongSortChoice choice) {
    _isPicked = true;
    state = choice;
    _store.save(
      SavedSongSort(
        sortKeyName: choice.key.name,
        isDescending: choice.direction == SortDirection.descending,
      ),
    );
  }
}

final songSortProvider = NotifierProvider<SongSortNotifier, SongSortChoice>(
  SongSortNotifier.new,
);

/// The Filter sheet's picks. Not saved: they reset when the app closes.
class SongFilterNotifier extends Notifier<FilterSelection> {
  @override
  FilterSelection build() => FilterSelection.none;

  void toggleStyle(String label) => state = state.toggleStyle(label);
  void toggleLanguage(String code) => state = state.toggleLanguage(code);
  void toggleVoice(SongVoice voice) => state = state.toggleVoice(voice);
  void toggleMood(SongMood mood) => state = state.toggleMood(mood);
  void toggleSound(SoundTag tag) => state = state.toggleSound(tag);
  void toggleInstrument(InstrumentTag tag) =>
      state = state.toggleInstrument(tag);

  /// [range] null means any tempo.
  void setBpm(BpmRange? range) => state = state.copyWith(bpm: () => range);

  /// A tempo preset chip: tapping the chip that is on turns it off.
  void togglePreset(BpmRange preset) =>
      setBpm(state.bpm == preset ? null : preset);

  /// Clears every pick and returns the old ones, for Undo.
  FilterSelection clear() {
    final before = state;
    state = FilterSelection.none;
    return before;
  }

  void restore(FilterSelection selection) => state = selection;
}

final songFilterProvider =
    NotifierProvider<SongFilterNotifier, FilterSelection>(
      SongFilterNotifier.new,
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

  /// Filters are on and apply (AI on, analysis started).
  final bool isFilterActive;

  int get shownSongCount => songIdsInOrder.length;
}

/// Whether the Filter button shows: AI on and analysis started (spec §4.4).
final libraryFilterAvailableProvider = Provider<AsyncValue<bool>>((ref) {
  return ref
      .watch(libraryTagsProvider)
      .whenData((tags) => tags.analysedSongCount > 0);
});

/// The Songs tab: filter, then sort in the background.
final songsTabProvider = FutureProvider<SongsTabView>((ref) async {
  final songs = await ref.watch(librarySongsProvider.future);
  final sort = ref.watch(songSortProvider);
  final selection = ref.watch(songFilterProvider);
  final isAiOn = ref.watch(aiEnabledProvider);

  var shown = songs;
  var isFilterActive = false;
  if (isAiOn && !selection.isEmpty) {
    final tags = await ref.watch(libraryTagsProvider.future);
    if (tags.analysedSongCount > 0) {
      isFilterActive = true;
      shown = [
        for (final song in songs)
          if (passesFilter(tags.filterTags[song.id], selection)) song,
      ];
    }
  }
  final entries = await sortSongsInBackground(shown, sort);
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
