import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'analysis/analysis_running.dart';
import 'chords/library_progressions_repository.dart';
import 'providers.dart';
import 'repositories/smart_playlist_repository.dart';

export 'repositories/smart_playlist_repository.dart';

/// Live smart playlists for the Playlists tab, a smart playlist's page, the car, Search and
/// Export. All of them, also while the AI features are off: those that then don't work
/// (`SmartPlaylist.worksWith`) are for the screens to grey out or leave out.

/// Plays change after every song, and each one can change the Play count rule's songs: wait
/// this long after the last play before working the playlists out again.
const Duration smartPlaylistPlaysDebounce = Duration(seconds: 5);

/// Every smart playlist in creation order, live.
final smartPlaylistsProvider = StreamProvider<List<SmartPlaylist>>(
  (ref) => ref.watch(smartPlaylistRepositoryProvider).watchAll(),
);

/// What the rules look at, but for the chord progressions: loaded again when songs, tags, fixes,
/// favourites or ratings change, and [smartPlaylistPlaysDebounce] after plays.
final _libraryWithoutProgressionsProvider = FutureProvider<SmartLibrary>((ref) async {
  final db = ref.watch(databaseProvider);
  final changes = db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.songs,
          db.songAnalysis,
          db.labelFixes,
          db.tagFamilyFixes,
          db.favourites,
          db.ratings,
        ]),
      )
      .listen((_) => ref.invalidateSelf());
  Timer? playsTimer;
  final plays = db.tableUpdates(TableUpdateQuery.onTable(db.playEvents)).listen((_) {
    playsTimer?.cancel();
    playsTimer = Timer(smartPlaylistPlaysDebounce, ref.invalidateSelf);
  });
  ref.onDispose(() {
    changes.cancel();
    plays.cancel();
    playsTimer?.cancel();
  });
  return ref.watch(smartPlaylistRepositoryProvider).loadLibrary();
});

/// Everything the rules look at. The rule builder's live counts use it with
/// `songIdsMatchingSmartRules`.
final smartLibraryProvider = FutureProvider<SmartLibrary>((ref) async {
  final library = ref.watch(_libraryWithoutProgressionsProvider.future);
  final progressions = ref.watch(libraryProgressionsProvider.future);
  return (await library).withProgressions(await progressions);
});

/// A smart playlist with the songs its rules match now.
@immutable
class SmartPlaylistSongs {
  const SmartPlaylistSongs({
    required this.playlist,
    required this.songIds,
    this.soFar,
    this.waitingSongCount = 0,
  });

  final SmartPlaylist playlist;

  /// By title.
  final List<int> songIds;

  /// Why more songs may match later; null: these are all.
  final SmartSoFar? soFar;

  /// The songs with chords whose progressions are not worked out yet.
  final int waitingSongCount;

  /// "37 songs so far".
  bool get isSoFar => soFar != null;

  /// Songs may be missing because their chord progressions are not worked out, or could not be.
  bool get lacksProgressions =>
      soFar == SmartSoFar.progressions || soFar == SmartSoFar.progressionsFailed;

  int get songCount => songIds.length;
}

typedef _SmartSongIds = ({Map<int, List<int>> byPlaylistId, int waitingSongCount});

/// The song ids (by title) of the smart playlists without a chord progression rule, worked out in a
/// background isolate. Chords do not concern them, so new chords do not work them out again.
final _plainSongIdsProvider = FutureProvider<Map<int, List<int>>>((ref) async {
  final playlists = await ref.watch(smartPlaylistsProvider.future);
  final library = await ref.watch(_libraryWithoutProgressionsProvider.future);
  return songIdsOfSmartPlaylistsInBackground([
    for (final playlist in playlists)
      if (!playlist.usesProgressions) playlist,
  ], library);
});

/// The same of the smart playlists with a chord progression rule. Without any, nothing is loaded.
final _progressionSongIdsProvider = FutureProvider<_SmartSongIds>((ref) async {
  final playlists = [
    for (final playlist in await ref.watch(smartPlaylistsProvider.future))
      if (playlist.usesProgressions) playlist,
  ];
  if (playlists.isEmpty) return (byPlaylistId: const <int, List<int>>{}, waitingSongCount: 0);
  final library = await ref.watch(smartLibraryProvider.future);
  return (
    byPlaylistId: await songIdsOfSmartPlaylistsInBackground(playlists, library),
    waitingSongCount: library.progressions.waitingSongIds.length,
  );
});

/// Every smart playlist with its songs, in creation order (Playlists tab, car, Search, Export
/// all).
final smartPlaylistSongsProvider = FutureProvider<List<SmartPlaylistSongs>>((ref) async {
  final playlists = await ref.watch(smartPlaylistsProvider.future);
  final plain = await ref.watch(_plainSongIdsProvider.future);
  final progression = await ref.watch(_progressionSongIdsProvider.future);
  final running = ref.watch(isAnalysisRunningProvider);
  final isWaiting = progression.waitingSongCount > 0;
  final hasFailed = isWaiting && ref.watch(hasProgressionsFailedProvider);
  return [
    for (final playlist in playlists)
      SmartPlaylistSongs(
        playlist: playlist,
        // A playlist saved after the last evaluation shows no songs until it is worked out.
        songIds: plain[playlist.id] ?? progression.byPlaylistId[playlist.id] ?? const [],
        soFar: smartSoFarOf(
          playlist.rules,
          isAnalysisRunning: running,
          isWaitingForProgressions: isWaiting,
          hasProgressionsFailed: hasFailed,
        ),
        waitingSongCount: progression.waitingSongCount,
      ),
  ];
});

/// The smart playlists as they are now, also those that still wait for chord progressions
/// ([SmartPlaylistSongs.lacksProgressions]).
///
/// Listened to while it loads: a provider nobody listens to pauses, so if the songs changed during
/// the load a plain read's future would never complete.
Future<List<SmartPlaylistSongs>> readSmartPlaylistsNow(Ref ref) async {
  final subscription = ref.listen(smartPlaylistSongsProvider.future, (_, _) {});
  try {
    return await subscription.read();
  } finally {
    subscription.close();
  }
}

/// The smart playlists for Export, which takes their songs only once: waits until the chord
/// progressions of every song are worked out, if a playlist has a rule on them. When that failed, it has
/// it tried once more; those playlists are still [SmartSoFar.progressionsFailed] when that fails too. Only
/// for something the user asked for: what calls it again after each change would never stop trying.
Future<List<SmartPlaylistSongs>> readSmartPlaylistsOnce(Ref ref) async {
  final subscription = ref.listen(smartPlaylistSongsProvider.future, (_, _) {});
  try {
    var playlists = await subscription.read();
    if (playlists.any((playlist) => playlist.soFar == SmartSoFar.progressionsFailed)) {
      await ref.read(progressionsUpdaterProvider.notifier).bringUpToDate();
      playlists = await subscription.read();
    }
    while (playlists.any((playlist) => playlist.soFar == SmartSoFar.progressions)) {
      final next = Completer<void>();
      final changes = ref.listen(smartPlaylistSongsProvider, (_, state) {
        if (!state.isLoading && !next.isCompleted) next.complete();
      });
      try {
        // Changed since it was read: no need to wait for the next one.
        if (identical(changes.read().value, playlists)) await next.future;
      } finally {
        changes.close();
      }
      playlists = await subscription.read();
    }
    return playlists;
  } finally {
    subscription.close();
  }
}

/// One smart playlist with its songs; null when it does not exist (deleted).
final smartPlaylistSongsByIdProvider = FutureProvider.family<SmartPlaylistSongs?, int>((
  ref,
  id,
) async {
  final all = await ref.watch(smartPlaylistSongsProvider.future);
  return all.where((p) => p.playlist.id == id).firstOrNull;
});
