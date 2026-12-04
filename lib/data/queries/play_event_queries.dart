import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

part 'play_event_queries.g.dart';

/// A song and how often it was played in a period.
class SongPlayCount {
  const SongPlayCount(this.songId, this.playCount);
  final int songId;
  final int playCount;

  @override
  bool operator ==(Object other) =>
      other is SongPlayCount &&
      other.songId == songId &&
      other.playCount == playCount;

  @override
  int get hashCode => Object.hash(songId, playCount);

  @override
  String toString() => 'SongPlayCount($songId, $playCount)';
}

@DriftAccessor(tables: [PlayEvents])
class PlayEventQueries extends DatabaseAccessor<AppDatabase>
    with _$PlayEventQueriesMixin {
  PlayEventQueries(super.attachedDatabase);

  Future<int> insertEvent(PlayEventsCompanion event) =>
      into(playEvents).insert(event);

  /// Distinct song ids, the most recently started first.
  Future<List<int>> recentlyPlayedSongIds(int limit) async =>
      _songIds(await _recentlyPlayed(limit).get());

  /// [recentlyPlayedSongIds], re-emitted after every recorded play.
  Stream<List<int>> watchRecentlyPlayedSongIds(int limit) =>
      _recentlyPlayed(limit).watch().map(_songIds);

  JoinedSelectStatement<HasResultSet, dynamic> _recentlyPlayed(int limit) {
    final lastStarted = playEvents.startedAt.max();
    return selectOnly(playEvents)
      ..addColumns([playEvents.songId, lastStarted])
      ..groupBy([playEvents.songId])
      ..orderBy([
        OrderingTerm.desc(lastStarted),
        OrderingTerm.desc(playEvents.songId),
      ])
      ..limit(limit);
  }

  List<int> _songIds(List<TypedResult> rows) =>
      [for (final row in rows) row.read(playEvents.songId)!];

  /// Song ids of the last [limit] plays, newest first (a song may repeat).
  Future<List<int>> lastPlayedSongIds(int limit) async {
    final query = selectOnly(playEvents)
      ..addColumns([playEvents.songId])
      ..orderBy([
        OrderingTerm.desc(playEvents.startedAt),
        OrderingTerm.desc(playEvents.id),
      ])
      ..limit(limit);
    return [for (final row in await query.get()) row.read(playEvents.songId)!];
  }

  /// Completed plays per song since [since], most first (ties by song id).
  Future<List<SongPlayCount>> completedPlayCountsSince(
      DateTime since, int limit) async {
    final count = playEvents.id.count();
    final query = selectOnly(playEvents)
      ..addColumns([playEvents.songId, count])
      ..where(playEvents.startedAt.isBiggerOrEqualValue(since) &
          playEvents.outcome.equalsValue(PlayOutcome.completed))
      ..groupBy([playEvents.songId])
      ..orderBy([OrderingTerm.desc(count), OrderingTerm.asc(playEvents.songId)])
      ..limit(limit);
    return [
      for (final row in await query.get())
        SongPlayCount(row.read(playEvents.songId)!, row.read(count)!),
    ];
  }
}
