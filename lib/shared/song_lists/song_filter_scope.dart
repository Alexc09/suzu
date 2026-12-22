import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../data/logic/song_filter.dart';
import 'library_tags.dart';

/// The picks of one list's Filter sheet. Library › Songs keeps one until the app closes; each
/// playlist page has its own.
class SongFilterNotifier extends Notifier<FilterSelection> {
  @override
  FilterSelection build() => FilterSelection.none;

  void setName(String name) => state = state.copyWith(name: name);
  void toggleAddedYear(AddedYear year) => state = state.toggleAddedYear(year);
  void clearAddedYears() => state = state.copyWith(addedYears: const {});
  void tapStar(int stars) => state = state.tapStar(stars);
  void clearStars() => state = state.copyWith(minStars: () => null);
  void toggleStyle(String label) => state = state.toggleStyle(label);
  void toggleLanguage(String code) => state = state.toggleLanguage(code);
  void toggleVoice(SongVoice voice) => state = state.toggleVoice(voice);
  void toggleMood(SongMood mood) => state = state.toggleMood(mood);
  void toggleInstrument(InstrumentTag tag) => state = state.toggleInstrument(tag);
  void toggleProgression(String name) => state = state.toggleProgression(name);

  /// [range] null means any tempo.
  void setBpm(BpmRange? range) => state = state.copyWith(bpm: () => range);

  /// A tempo preset chip: tapping the chip that is on turns it off.
  void togglePreset(BpmRange preset) => setBpm(state.bpm == preset ? null : preset);

  /// Clears every pick and returns the old ones, for Undo.
  FilterSelection clear() {
    final before = state;
    state = FilterSelection.none;
    return before;
  }

  /// Undo of [clear]. Its message can outlive the playlist page the picks belonged to.
  void restore(FilterSelection selection) {
    if (ref.mounted) state = selection;
  }
}

/// A list that can be filtered: what the Filter button, its sheet and the chips under it work on.
@immutable
class SongFilterScope {
  const SongFilterScope({required this.songs, required this.filter, this.hasNameAndDate = false});

  /// Every song of the list, whatever is picked.
  final ProviderListenable<AsyncValue<List<LibrarySong>>> songs;
  final NotifierProvider<SongFilterNotifier, FilterSelection> filter;

  /// The sheet also has Name and Date added (playlists).
  final bool hasNameAndDate;
}

/// The picks of [filter] that apply now: without those that need the AI's tags while there are
/// none. What the list, the Filter button and the chips under it go by. [watch] is a `ref.watch`.
FilterSelection activeFilterOf(
  T Function<T>(ProviderListenable<T> provider) watch,
  NotifierProvider<SongFilterNotifier, FilterSelection> filter,
) {
  final selection = watch(filter);
  // Tags are read only when a pick needs them.
  if (!selection.needsTags) return selection;
  return watch(libraryTagFiltersAvailableProvider).value ?? false
      ? selection
      : selection.withoutTags;
}
