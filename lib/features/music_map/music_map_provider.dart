import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/ai_enabled.dart';
import '../../data/music_map/music_map.dart';
import '../../data/providers.dart';
import '../../shared/song_lists/library_songs.dart';
import '../../shared/song_lists/library_tags.dart';

/// Plays per song, read once when the map opens: a play while it is open must not reorder it.
final _mapPlayCountsProvider = FutureProvider.autoDispose<Map<int, int>>(
  (ref) => ref.watch(playHistoryRepositoryProvider).allTimePlayCounts(),
);

/// The music map, live: it follows scans, deletes and their Undo, new analyses and the user's tag
/// fixes. Null while the AI features are off, and then nothing is loaded for it. It never needs the
/// sound data.
final musicMapProvider = FutureProvider.autoDispose<MusicMap?>((ref) async {
  if (!ref.watch(aiEnabledProvider)) return null;
  final factsRepository = ref.watch(songFactsRepositoryProvider);
  final tuning = ref.watch(tuningProvider).musicMap;
  final songsLoad = ref.watch(librarySongsProvider.future);
  final playCountsLoad = ref.watch(_mapPlayCountsProvider.future);
  // Also loads again after a "Mix or one piece?" answer, so the mixes below are read again too.
  final tags = await ref.watch(libraryTagsProvider.future);
  final songs = await songsLoad;
  return buildMusicMap(
    songIds: songs.map((song) => song.id),
    facts: tags.filterTags,
    longMixIds: await factsRepository.mixSongIds(),
    playCounts: await playCountsLoad,
    tuning: tuning,
  );
});

/// Loads the map again after an error, with everything it reads: the map alone would only give the
/// same error once more.
void reloadMusicMap(WidgetRef ref) {
  ref.invalidate(librarySongsProvider);
  ref.invalidate(libraryTagsProvider);
  ref.invalidate(_mapPlayCountsProvider);
  ref.invalidate(musicMapProvider);
}
