import '../clock.dart';
import '../database/app_database.dart';
import '../queries/play_event_queries.dart';

export '../queries/play_event_queries.dart' show SongPlayCount;

/// Play events: feeds Recently played, Most played, Stats and the AI rows.
class PlayHistoryRepository {
  PlayHistoryRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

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
    return _db.playEventQueries.insertEvent(PlayEventsCompanion.insert(
      songId: songId,
      startedAt: startedAt ?? _clock().subtract(Duration(milliseconds: playedMs)),
      playedMs: playedMs,
      outcome: outcome,
    ));
  }

  /// Distinct songs, most recently played first.
  Future<List<int>> recentlyPlayedSongIds(int limit) =>
      _db.playEventQueries.recentlyPlayedSongIds(limit);

  /// [recentlyPlayedSongIds], live: re-emitted after every recorded play.
  Stream<List<int>> watchRecentlyPlayedSongIds(int limit) =>
      _db.playEventQueries.watchRecentlyPlayedSongIds(limit);

  /// The last [limit] plays, newest first (a song may repeat).
  Future<List<int>> lastPlayedSongIds(int limit) =>
      _db.playEventQueries.lastPlayedSongIds(limit);

  /// Songs with the most completed plays since the 1st of this month
  /// (local time), most first. Skips are not counted as plays.
  Future<List<SongPlayCount>> mostPlayedThisMonth(int limit) {
    final now = _clock();
    return _db.playEventQueries
        .completedPlayCountsSince(DateTime(now.year, now.month), limit);
  }
}
