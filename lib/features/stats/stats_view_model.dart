import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/logic/listening_table.dart';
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

/// What Stats › Listening shows: when the user listened, the most played songs and the top artists
/// over the same days (`stats` in tuning.json), counted by the play rule.
@immutable
class StatsListening {
  StatsListening({
    required this.table,
    required this.mostPlayed,
    required this.topArtists,
    this.topArtistSong,
    this.hasPlays = true,
  });

  final ListeningTable table;

  /// Most plays first; a song whose file is gone is left out.
  final List<StatsSong> mostPlayed;
  final List<ArtistPlayCount> topArtists;

  /// The top artist's most played song: its cover stands for the artist.
  final StatsSong? topArtistSong;

  /// False: nothing counted as a play in these days, and the page shows its empty card.
  final bool hasPlays;

  int get weekCount => table.dayCount ~/ DateTime.daysPerWeek;

  /// All listening is from the last 7 days: the charts show those days instead of the weeks, so
  /// time before the app recorded anything never shows as weeks without music.
  late final bool isOneWeek =
      table.lastDays(DateTime.daysPerWeek).totalMs == table.totalMs;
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
    ?stats.topArtistSongId,
  ]);
  final byId = {for (final Song row in rows) row.id: row};
  StatsSong? shown(int? songId, int playCount) {
    final song = byId[songId];
    // A song whose file is gone can't play, so it is left out, as on Home.
    if (song == null || song.isMissing) return null;
    return StatsSong(
      id: song.id,
      mediaStoreId: song.mediaStoreId,
      title: song.title,
      artist: song.artist,
      playCount: playCount,
    );
  }

  return StatsListening(
    table: stats.table,
    mostPlayed: [
      for (final played in stats.mostPlayed) ?shown(played.songId, played.playCount),
    ],
    topArtists: stats.topArtists,
    topArtistSong: shown(stats.topArtistSongId, 0),
    hasPlays: stats.hasPlays,
  );
});
