import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/database/reload_on_table_updates.dart';
import '../../data/logic/listening_table.dart';
import '../../data/providers.dart';
import '../../data/repositories/library_repository.dart';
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

  StatsSong.of(Song song, {required this.playCount})
    : id = song.id,
      mediaStoreId = song.mediaStoreId,
      title = song.title,
      artist = song.artist;

  final int id;
  final int mediaStoreId;
  final String title;
  final String artist;
  final int playCount;
}

/// The rows of [songIds] whose file is here, by id: a song whose file is gone can't play, so it is
/// left out, as on Home.
Future<Map<int, Song>> playableSongs(LibraryRepository library, Iterable<int> songIds) async => {
  for (final song in await library.songsByIds(songIds))
    if (!song.isMissing) song.id: song,
};

extension StatsSongs on Map<int, Song> {
  /// The song as Stats shows it, or null when it is not among these.
  StatsSong? shown(int? songId, int playCount) => switch (this[songId]) {
    final song? => StatsSong.of(song, playCount: playCount),
    null => null,
  };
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
  late final bool isOneWeek = table.lastDays(DateTime.daysPerWeek).totalMs == table.totalMs;
}

final statsListeningProvider = FutureProvider.autoDispose<StatsListening>((ref) async {
  // The page follows new listening, and songs that go or come back, while open.
  final db = ref.watch(databaseProvider);
  reloadOnTableUpdates(ref, db, [db.playEvents, db.songs]);
  final sizes = ref.read(tuningProvider).stats;
  final stats = await ref
      .read(playHistoryRepositoryProvider)
      .listeningStats(
        weekCount: sizes.listeningWeekCount,
        songCount: sizes.mostPlayedSongCount,
        artistCount: sizes.topArtistCount,
      );
  final songs = await playableSongs(ref.read(libraryRepositoryProvider), [
    for (final played in stats.mostPlayed) played.songId,
    ?stats.topArtistSongId,
  ]);
  return StatsListening(
    table: stats.table,
    mostPlayed: [
      for (final played in stats.mostPlayed) ?songs.shown(played.songId, played.playCount),
    ],
    topArtists: stats.topArtists,
    topArtistSong: songs.shown(stats.topArtistSongId, 0),
    hasPlays: stats.hasPlays,
  );
});
