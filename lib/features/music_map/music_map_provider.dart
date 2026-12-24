import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/ai_enabled.dart';
import '../../data/analysis/analysis_running.dart';
import '../../data/music_map/map_kind.dart';
import '../../data/music_map/map_parts_choice.dart';
import '../../data/music_map/music_map.dart';
import '../../data/providers.dart';
import '../../data/queries/library_song.dart';
import '../../data/settings/map_parts_store.dart';
import '../../data/settings/settings_providers.dart';
import '../../shared/song_lists/library_songs.dart';
import '../../shared/song_lists/library_tags.dart';

/// Plays per song, read once when the map opens: a play while it is open must not reorder it.
final _mapPlayCountsProvider = FutureProvider.autoDispose<Map<int, int>>(
  (ref) => ref.watch(playHistoryRepositoryProvider).allTimePlayCounts(),
);

/// The styles with a neighbourhood of their own, chosen once when the map opens: while it is open,
/// songs move between the places but the places stay. So everything here is read, never watched.
final _shownMapPartsProvider = FutureProvider.autoDispose<List<MapKind>>((ref) async {
  // All before the first await: after it the map may be closed, and then `ref` can't be used.
  final store = ref.read(mapPartsStoreProvider);
  final tuning = ref.read(tuningProvider).musicMap;
  final factsRepository = ref.read(songFactsRepositoryProvider);
  final songsLoad = ref.read(librarySongsProvider.future);
  final tagsLoad = ref.read(libraryTagsProvider.future);
  final failedLoad = ref.read(failedAnalysisProvider.future);
  final tags = await tagsLoad;
  final songs = await songsLoad;
  final longMixIds = await factsRepository.mixSongIds();
  final saved = await store.read();

  final withEveryPart = buildMusicMap(
    songIds: songs.map((song) => song.id),
    facts: tags.filterTags,
    longMixIds: longMixIds,
    failedSongIds: _failedAmong(songs, await failedLoad),
    playCounts: const {},
    shownParts: null,
  );
  final parts = chooseMapParts(
    songCounts: {
      for (final MapEntry(key: kind, value: songIds) in withEveryPart.songIdsByKind.entries)
        kind: songIds.length,
    },
    notYetCount: withEveryPart.notYetSongIds.length,
    saved: saved,
    tuning: tuning,
  );
  if (!listEquals(parts, saved)) unawaited(_save(parts, store));
  return parts;
});

/// The library's ids of the songs with these [mediaStoreIds].
Set<int> _failedAmong(List<LibrarySong> songs, Set<int> mediaStoreIds) => {
  for (final song in songs)
    if (mediaStoreIds.contains(song.mediaStoreId)) song.id,
};

/// The map shows also when its parts can't be saved; the next opening chooses again.
Future<void> _save(List<MapKind> parts, MapPartsStore store) async {
  try {
    await store.save(parts);
  } on Object catch (error) {
    debugPrint('Music map: could not save its parts: $error');
  }
}

/// The music map, live: it follows scans, deletes and their Undo, new analyses and the user's tag
/// fixes. Null while the AI features are off, and then nothing is loaded for it. It never needs the
/// sound data. Whoever watches this opens the map: the parts that show are chosen and saved.
final musicMapProvider = FutureProvider.autoDispose<MusicMap?>((ref) async {
  if (!ref.watch(aiEnabledProvider)) return null;
  final factsRepository = ref.watch(songFactsRepositoryProvider);
  final songsLoad = ref.watch(librarySongsProvider.future);
  final playCountsLoad = ref.watch(_mapPlayCountsProvider.future);
  final failedLoad = ref.watch(failedAnalysisProvider.future);
  // Watched before the first await, so nothing can drop the choice while the map loads again.
  final shownPartsLoad = ref.watch(_shownMapPartsProvider.future);
  // Also loads again after a "Mix or one piece?" answer, so the mixes below are read again too.
  final tags = await ref.watch(libraryTagsProvider.future);
  final songs = await songsLoad;
  return buildMusicMap(
    songIds: songs.map((song) => song.id),
    facts: tags.filterTags,
    longMixIds: await factsRepository.mixSongIds(),
    failedSongIds: _failedAmong(songs, await failedLoad),
    playCounts: await playCountsLoad,
    shownParts: await shownPartsLoad,
  );
});

typedef MapSong = ({LibrarySong song, int plays});

/// The songs of one neighbourhood in the map's order, the most played first. A song that has just
/// left the library is left out, also while the map still has it.
final mapSongsOfKindProvider = Provider.autoDispose.family<List<MapSong>, MapKind>((ref, kind) {
  final ids = ref.watch(musicMapProvider).value?.songIdsOf(kind) ?? const [];
  final songs = ref.watch(librarySongsByIdProvider).value ?? const {};
  final plays = ref.watch(_mapPlayCountsProvider).value ?? const {};
  return [
    for (final id in ids)
      if (songs[id] case final song?) (song: song, plays: plays[id] ?? 0),
  ];
});

/// Loads the map again after an error, with everything it reads: the map alone would only give the
/// same error once more.
void reloadMusicMap(WidgetRef ref) {
  ref.invalidate(librarySongsProvider);
  ref.invalidate(libraryTagsProvider);
  ref.invalidate(_mapPlayCountsProvider);
  // Only a choice that failed: one that was made holds while the map is open.
  if (ref.read(_shownMapPartsProvider).hasError) ref.invalidate(_shownMapPartsProvider);
  ref.invalidate(musicMapProvider);
}
