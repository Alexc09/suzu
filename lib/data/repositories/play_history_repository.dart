import 'package:drift/drift.dart' show Value;

import '../../platform/models.dart' show FinishedPlay, SongPlayOutcome;
import '../clock.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../logic/listening_table.dart';
import '../queries/play_event_queries.dart';

export '../queries/play_event_queries.dart' show ArtistPlayCount, SongPlayCount;

/// Play events: feeds Recently played, Most played, Stats and the AI rows. "Played" always
/// means the play rule in [PlayTuning] (`plays` in tuning.json).
class PlayHistoryRepository {
  PlayHistoryRepository(this._db, this._clock, this._rule);

  final AppDatabase _db;
  final Clock _clock;
  final PlayTuning _rule;

  /// Records one play. [startedAt] defaults to now minus [playedMs].
  Future<void> recordPlay({
    required int songId,
    required int playedMs,
    required PlayOutcome outcome,
    DateTime? startedAt,
  }) {
    if (playedMs < 0) {
      throw ArgumentError.value(playedMs, 'playedMs', 'must not be negative');
    }
    return _db.playEventQueries.insertEvent(
      PlayEventsCompanion.insert(
        songId: songId,
        startedAt: startedAt ?? _clock().subtract(Duration(milliseconds: playedMs)),
        playedMs: playedMs,
        outcome: outcome,
      ),
    );
  }

  /// Saves the playback service's finished songs in one batch. A play already saved (same
  /// key) is skipped, and so is a song that is no longer in the library.
  Future<void> savePlays(List<FinishedPlay> plays) async {
    if (plays.isEmpty) return;
    final known = {
      for (final song in await _db.songQueries.songsByIds({for (final play in plays) play.songId}))
        song.id,
    };
    await _db.playEventQueries.insertEvents([
      for (final play in plays)
        if (known.contains(play.songId))
          PlayEventsCompanion.insert(
            songId: play.songId,
            startedAt: play.startedAt,
            playedMs: play.playedMs,
            outcome: switch (play.outcome) {
              SongPlayOutcome.completed => PlayOutcome.completed,
              SongPlayOutcome.skipped => PlayOutcome.skipped,
            },
            playKey: Value(play.playKey),
          ),
    ]);
  }

  /// Distinct songs, most recently played first.
  Future<List<int>> recentlyPlayedSongIds(int limit) =>
      _db.playEventQueries.recentlyPlayedSongIds(_rule, limit);

  /// [recentlyPlayedSongIds], live: re-emitted after every recorded play.
  Stream<List<int>> watchRecentlyPlayedSongIds(int limit) =>
      _db.playEventQueries.watchRecentlyPlayedSongIds(_rule, limit);

  /// The last [limit] plays, newest first (a song may repeat).
  Future<List<int>> lastPlayedSongIds(int limit) =>
      _db.playEventQueries.lastPlayedSongIds(_rule, limit);

  /// Songs with the most plays since the 1st of this month (local time), most first.
  Future<List<SongPlayCount>> mostPlayedThisMonth(int limit) {
    final now = _clock();
    return _db.playEventQueries.playCountsSince(_rule, DateTime(now.year, now.month), limit);
  }

  /// How often each song was played, ever. Songs never played are left out.
  Future<Map<int, int>> allTimePlayCounts() => _db.playEventQueries.allTimePlayCounts(_rule);

  /// Stats › Listening over the last [weekCount] × 7 days, today included.
  Future<ListeningStats> listeningStats({
    required int weekCount,
    required int songCount,
    required int artistCount,
  }) async {
    final now = _clock();
    final dayCount = DateTime.daysPerWeek * weekCount;
    final since = ListeningTable.firstDayOf(now, dayCount);
    final queries = _db.playEventQueries;
    final topArtists = await queries.artistPlayCountsSince(_rule, since, artistCount);
    return ListeningStats(
      table: ListeningTable.of(
        // A song that began before midnight of the first day may have played into it.
        await queries.listeningSpansSince(since.subtract(const Duration(days: 1))),
        now: now,
        dayCount: dayCount,
      ),
      mostPlayed: await queries.playCountsSince(_rule, since, songCount),
      hasPlays: await queries.hasPlaysSince(_rule, since),
      topArtists: topArtists,
      topArtistSongId: topArtists.isEmpty
          ? null
          : await queries.topSongIdOfArtist(_rule, topArtists.first.artist, since),
    );
  }
}

/// What Stats › Listening shows.
class ListeningStats {
  const ListeningStats({
    required this.table,
    required this.mostPlayed,
    required this.hasPlays,
    required this.topArtists,
    required this.topArtistSongId,
  });

  final ListeningTable table;
  final List<SongPlayCount> mostPlayed;
  final List<ArtistPlayCount> topArtists;

  /// The top artist's most played song: its cover stands for the artist.
  final int? topArtistSongId;

  /// Nothing counted as a play in the span: Stats shows its empty card.
  final bool hasPlays;
}
