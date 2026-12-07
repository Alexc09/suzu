import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/ai_enabled.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/song_filter.dart';
import '../../data/providers.dart';

/// Stars (1–5) by song id, live; songs without a rating are left out.
final songRatingsProvider = StreamProvider<Map<int, int>>(
  (ref) => ref.watch(favouritesRepositoryProvider).watchRatings(),
);

/// Loads [ref] again when songs, tags or the user's fixes change (a scan, Delete from phone and
/// its Undo, a fix), so tag-based views follow. A direct subscription, because watching a
/// `StreamProvider<void>` of these ticks reloaded only on the first change
/// (missing_songs_tags_test).
void _reloadOnTagTableChanges(Ref ref) {
  final db = ref.watch(databaseProvider);
  final changes = db
      .tableUpdates(
        TableUpdateQuery.onAllTables([db.songs, db.songAnalysis, db.labelFixes, db.tagFamilyFixes]),
      )
      .listen((_) => ref.invalidateSelf());
  ref.onDispose(changes.cancel);
}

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
  _reloadOnTagTableChanges(ref);
  final facts = await ref.watch(songFactsRepositoryProvider).libraryFacts();
  final filterTags = facts.factsBySongId;
  return LibraryTags(
    analysedSongCount: filterTags.length,
    labels: facts.labels,
    filterTags: filterTags,
    bpmBounds: bpmBoundsOf(filterTags.values),
  );
});

/// Whether the filter groups that use the AI's tags show and apply: AI features on and analysis
/// started (spec §4.4). Name, Date added and Rating need neither.
final libraryTagFiltersAvailableProvider = Provider<AsyncValue<bool>>((ref) {
  if (!ref.watch(aiEnabledProvider)) return const AsyncData(false);
  return ref.watch(libraryTagsProvider).whenData((tags) => tags.analysedSongCount > 0);
});
