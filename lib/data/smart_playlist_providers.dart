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
/// Export. Hiding them while the AI features are off is the screens' job (`aiEnabledProvider`).

/// Plays change after every song, and each one can change the Play count rule's songs: wait
/// this long after the last play before working the playlists out again.
const Duration smartPlaylistPlaysDebounce = Duration(seconds: 5);

/// Every smart playlist in creation order, live.
final smartPlaylistsProvider = StreamProvider<List<SmartPlaylist>>(
  (ref) => ref.watch(smartPlaylistRepositoryProvider).watchAll(),
);

/// What the rules look at, loaded again when songs, tags, fixes, chords, favourites or ratings change,
/// and [smartPlaylistPlaysDebounce] after plays. The rule builder's live counts use it with
/// `songIdsMatchingSmartRules`.
final smartLibraryProvider = FutureProvider<SmartLibrary>((ref) async {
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
  final repository = ref.watch(smartPlaylistRepositoryProvider);
  final progressions = await ref.watch(libraryProgressionsProvider.future);
  return repository.loadLibrary(progressions: progressions);
});

/// A smart playlist with the songs its rules match now.
@immutable
class SmartPlaylistSongs {
  const SmartPlaylistSongs({required this.playlist, required this.songIds, required this.isSoFar});

  final SmartPlaylist playlist;

  /// By title.
  final List<int> songIds;

  /// "37 songs so far": analysis is running and a rule uses AI tags.
  final bool isSoFar;

  int get songCount => songIds.length;
}

/// Each smart playlist's song ids (by title), worked out in a background isolate.
final _smartSongIdsProvider = FutureProvider<Map<int, List<int>>>((ref) async {
  final playlists = await ref.watch(smartPlaylistsProvider.future);
  final library = await ref.watch(smartLibraryProvider.future);
  return songIdsOfSmartPlaylistsInBackground(playlists, library);
});

/// Every smart playlist with its songs, in creation order (Playlists tab, car, Search, Export
/// all).
final smartPlaylistSongsProvider = FutureProvider<List<SmartPlaylistSongs>>((ref) async {
  final playlists = await ref.watch(smartPlaylistsProvider.future);
  final songIds = await ref.watch(_smartSongIdsProvider.future);
  final running = ref.watch(isAnalysisRunningProvider);
  return [
    for (final playlist in playlists)
      SmartPlaylistSongs(
        playlist: playlist,
        // A playlist saved after the last evaluation shows no songs until it is worked out.
        songIds: songIds[playlist.id] ?? const [],
        isSoFar: isSmartCountSoFar(playlist.rules, isAnalysisRunning: running),
      ),
  ];
});

/// One smart playlist with its songs; null when it does not exist (deleted).
final smartPlaylistSongsByIdProvider = FutureProvider.family<SmartPlaylistSongs?, int>((
  ref,
  id,
) async {
  final all = await ref.watch(smartPlaylistSongsProvider.future);
  return all.where((p) => p.playlist.id == id).firstOrNull;
});
