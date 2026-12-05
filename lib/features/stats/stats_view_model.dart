import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/play_history_repository.dart';

/// A song as Stats › Listening shows it.
@immutable
class StatsSong {
  const StatsSong({
    required this.id,
    required this.mediaStoreId,
    required this.title,
    required this.artist,
    required this.playCount,
  });

  final int id;
  final int mediaStoreId;
  final String title;
  final String artist;
  final int playCount;
}

/// What Stats › Listening shows: listening time per 7-day span, most played songs and top
/// artists over the same span (`stats` in tuning.json), counted by the play rule.
@immutable
class StatsListening {
  const StatsListening({
    required this.playedMsPerWeek,
    required this.mostPlayed,
    required this.topArtists,
  });

  /// Oldest span first, as the chart shows them left to right; the last is the latest 7 days.
  final List<int> playedMsPerWeek;
  final List<StatsSong> mostPlayed;
  final List<ArtistPlayCount> topArtists;

  int get weekCount => playedMsPerWeek.length;
  int get totalPlayedMs => playedMsPerWeek.fold(0, (sum, ms) => sum + ms);

  /// Nothing counted as a play in the span: the page shows its empty card.
  bool get isEmpty => mostPlayed.isEmpty;
}

/// Ticks after each saved play, so the page follows new listening while open.
final _playsChangedProvider = StreamProvider.autoDispose<void>((ref) {
  final db = ref.watch(databaseProvider);
  return db.tableUpdates(TableUpdateQuery.onTable(db.playEvents)).map((_) {});
});

final statsListeningProvider = FutureProvider.autoDispose<StatsListening>((
  ref,
) async {
  ref.watch(_playsChangedProvider);
  final sizes = ref.read(tuningProvider).stats;
  final stats = await ref
      .read(playHistoryRepositoryProvider)
      .listeningStats(
        weekCount: sizes.listeningWeekCount,
        songCount: sizes.mostPlayedSongCount,
        artistCount: sizes.topArtistCount,
      );
  final rows = await ref.read(libraryRepositoryProvider).songsByIds([
    for (final played in stats.mostPlayed) played.songId,
  ]);
  final byId = {for (final Song row in rows) row.id: row};
  return StatsListening(
    playedMsPerWeek: stats.playedMsPerWeek.reversed.toList(),
    mostPlayed: [
      for (final played in stats.mostPlayed)
        // A song whose file is gone can't play, so it is left out, as on Home.
        if (byId[played.songId] case final song? when !song.isMissing)
          StatsSong(
            id: song.id,
            mediaStoreId: song.mediaStoreId,
            title: song.title,
            artist: song.artist,
            playCount: played.playCount,
          ),
    ],
    topArtists: stats.topArtists,
  );
});
