import 'package:drift/drift.dart';

import '../../core/format/artist_name.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../database/tables.dart';
import '../logic/listening_table.dart';
import '../logic/memory_facts.dart';

part 'play_event_queries.g.dart';

/// A song and how often it was played in a period.
class SongPlayCount {
  const SongPlayCount(this.songId, this.playCount);
  final int songId;
  final int playCount;

  @override
  bool operator ==(Object other) =>
      other is SongPlayCount && other.songId == songId && other.playCount == playCount;

  @override
  int get hashCode => Object.hash(songId, playCount);

  @override
  String toString() => 'SongPlayCount($songId, $playCount)';
}

/// An artist and how many plays their songs had in a period.
class ArtistPlayCount {
  const ArtistPlayCount(this.artist, this.playCount);
  final String artist;
  final int playCount;

  @override
  bool operator ==(Object other) =>
      other is ArtistPlayCount && other.artist == artist && other.playCount == playCount;

  @override
  int get hashCode => Object.hash(artist, playCount);

  @override
  String toString() => 'ArtistPlayCount($artist, $playCount)';
}

/// Stands for the play events of a span of time: how many there are and the id of the one saved last.
/// Ids are never used twice, so the mark changes with every event that comes or goes.
typedef PlaysMark = ({int count, int? lastId});

/// Play events. Every read that talks about "played" songs applies the play rule
/// ([PlayTuning]): a song skipped after a few seconds was not played.
@DriftAccessor(tables: [PlayEvents, Songs])
class PlayEventQueries extends DatabaseAccessor<AppDatabase> with _$PlayEventQueriesMixin {
  PlayEventQueries(super.attachedDatabase);

  Future<int> insertEvent(PlayEventsCompanion event) => into(playEvents).insert(event);

  /// Saves [events] in one batch. A play whose `playKey` is already saved is skipped, so the
  /// playback service's inbox can hand over the same play twice.
  Future<void> insertEvents(List<PlayEventsCompanion> events) =>
      batch((batch) => batch.insertAll(playEvents, events, mode: InsertMode.insertOrIgnore));

  /// [PlayTuning.counts] in SQL, for [playedMs] (that of [playEvents] when left out).
  Expression<bool> _counts(PlayTuning rule, [GeneratedColumn<int>? playedMs]) =>
      (playedMs ?? playEvents.playedMs).isBiggerOrEqualValue(rule.countMinMs) |
      (songs.durationMs.isBiggerThanValue(0) &
          ((playedMs ?? playEvents.playedMs) * const Constant(100)).isBiggerOrEqual(
            songs.durationMs * Constant(rule.countMinPercent),
          ));

  /// Plays of songs whose file is here: a song that is gone can't be shown or played, so it must
  /// take no place in a list with a limit.
  JoinedSelectStatement<HasResultSet, dynamic> _countedPlays(PlayTuning rule) =>
      _allCountedPlays(rule)..where(songs.isMissing.equals(false));

  JoinedSelectStatement<HasResultSet, dynamic> _allCountedPlays(PlayTuning rule) =>
      selectOnly(playEvents).join([
        innerJoin(songs, songs.id.equalsExp(playEvents.songId), useColumns: false),
      ])..where(_counts(rule));

  /// Groups by song without the index on the song (SQLite's unary plus). With a start date SQLite
  /// then takes the index on the start time, instead of walking through every play ever made.
  static const _perSong = CustomExpression<int>('+play_events.song_id');

  /// Distinct played song ids, the most recently started first.
  Future<List<int>> recentlyPlayedSongIds(PlayTuning rule, int limit) async =>
      _songIds(await _recentlyPlayed(rule, limit).get());

  /// [recentlyPlayedSongIds], re-emitted after every recorded play.
  Stream<List<int>> watchRecentlyPlayedSongIds(PlayTuning rule, int limit) =>
      _recentlyPlayed(rule, limit).watch().map(_songIds);

  JoinedSelectStatement<HasResultSet, dynamic> _recentlyPlayed(PlayTuning rule, int limit) {
    final lastStarted = playEvents.startedAt.max();
    return _countedPlays(rule)
      ..addColumns([playEvents.songId, lastStarted])
      ..groupBy([playEvents.songId])
      ..orderBy([OrderingTerm.desc(lastStarted), OrderingTerm.desc(playEvents.songId)])
      ..limit(limit);
  }

  List<int> _songIds(List<TypedResult> rows) => [
    for (final row in rows) row.read(playEvents.songId)!,
  ];

  /// Song ids of the last [limit] plays, newest first (a song may repeat).
  Future<List<int>> lastPlayedSongIds(PlayTuning rule, int limit) async {
    final query = _countedPlays(rule)
      ..addColumns([playEvents.songId])
      ..orderBy([OrderingTerm.desc(playEvents.startedAt), OrderingTerm.desc(playEvents.id)])
      ..limit(limit);
    return _songIds(await query.get());
  }

  /// Plays per song since [since], most first (ties by song id).
  Future<List<SongPlayCount>> playCountsSince(PlayTuning rule, DateTime since, int limit) async {
    final count = playEvents.id.count();
    final query = _countedPlays(rule)
      ..addColumns([playEvents.songId, count])
      ..where(playEvents.startedAt.isBiggerOrEqualValue(since))
      ..groupBy([_perSong])
      ..orderBy([OrderingTerm.desc(count), OrderingTerm.asc(playEvents.songId)])
      ..limit(limit);
    return [
      for (final row in await query.get())
        SongPlayCount(row.read(playEvents.songId)!, row.read(count)!),
    ];
  }

  /// All-time plays per song (the play rule applies), for smart playlists' Play count rule.
  /// Songs never played are left out.
  Future<Map<int, int>> allTimePlayCounts(PlayTuning rule) async {
    final count = playEvents.id.count();
    final query = _countedPlays(rule)
      ..addColumns([playEvents.songId, count])
      ..groupBy([playEvents.songId]);
    return {for (final row in await query.get()) row.read(playEvents.songId)!: row.read(count)!};
  }

  /// Plays per artist since [since], most first (ties by name). Songs with no artist, or
  /// one that only says "Unknown artist", are left out. Spaces around the name don't make another
  /// artist, as in the Library.
  Future<List<ArtistPlayCount>> artistPlayCountsSince(
    PlayTuning rule,
    DateTime since,
    int limit,
  ) async {
    final count = playEvents.id.count();
    final query = _countedPlays(rule)
      ..addColumns([songs.artist, count])
      ..where(playEvents.startedAt.isBiggerOrEqualValue(since) & songs.artist.equals('').not())
      ..groupBy([songs.artist]);
    final plays = <String, int>{};
    for (final row in await query.get()) {
      final artist = row.read(songs.artist)!.trim();
      if (isUnknownArtist(artist)) continue;
      plays[artist] = (plays[artist] ?? 0) + row.read(count)!;
    }
    final mostFirst =
        [for (final MapEntry(:key, :value) in plays.entries) ArtistPlayCount(key, value)]
          ..sort((a, b) {
            final byPlays = b.playCount.compareTo(a.playCount);
            return byPlays != 0 ? byPlays : a.artist.compareTo(b.artist);
          });
    return mostFirst.take(limit).toList();
  }

  /// Whether anything counted as a play since [since], also of songs whose file is gone since: the
  /// listening happened.
  Future<bool> hasPlaysSince(PlayTuning rule, DateTime since) async {
    final query = _allCountedPlays(rule)
      ..addColumns([playEvents.id])
      ..where(playEvents.startedAt.isBiggerOrEqualValue(since))
      ..limit(1);
    return (await query.get()).isNotEmpty;
  }

  /// When each play since [since] began and how long it played (every second counts, skips too).
  Future<List<ListeningSpan>> listeningSpansSince(DateTime since) async {
    final query = selectOnly(playEvents)
      ..addColumns([playEvents.startedAt, playEvents.playedMs])
      ..where(playEvents.startedAt.isBiggerOrEqualValue(since));
    return [
      for (final row in await query.get())
        (startedAt: row.read(playEvents.startedAt)!, playedMs: row.read(playEvents.playedMs)!),
    ];
  }

  /// The song of [artist], as [artistPlayCountsSince] names them, with the most plays since [since]
  /// (ties by song id), or null.
  Future<int?> topSongIdOfArtist(PlayTuning rule, String artist, DateTime since) async {
    final count = playEvents.id.count();
    final query = _countedPlays(rule)
      ..addColumns([playEvents.songId, songs.artist, count])
      ..where(playEvents.startedAt.isBiggerOrEqualValue(since) & songs.artist.contains(artist))
      ..groupBy([_perSong])
      ..orderBy([OrderingTerm.desc(count), OrderingTerm.asc(playEvents.songId)]);
    for (final row in await query.get()) {
      if (row.read(songs.artist)!.trim() == artist) return row.read(playEvents.songId);
    }
    return null;
  }

  /// When the first counted play between [from] and [before] began, also of a song whose file is
  /// gone since. Null without any.
  Future<DateTime?> firstPlayAt(
    PlayTuning rule, {
    required DateTime from,
    required DateTime before,
  }) async {
    final query = _allCountedPlays(rule)
      ..addColumns([playEvents.startedAt])
      ..where(_isStartedIn(playEvents.startedAt, from, before))
      ..orderBy([OrderingTerm.asc(playEvents.startedAt)])
      ..limit(1);
    return (await query.getSingleOrNull())?.read(playEvents.startedAt);
  }

  /// For each of [spans], whether a counted play began in it, in one query. Also of songs whose file
  /// is gone since: the listening happened.
  Future<List<bool>> hasPlaysIn(
    PlayTuning rule,
    List<({DateTime start, DateTime end})> spans,
  ) async {
    if (spans.isEmpty) return const [];
    final columns = [
      for (final span in spans)
        existsQuery(
          _allCountedPlays(rule)
            ..addColumns([playEvents.id])
            ..where(_isStartedIn(playEvents.startedAt, span.start, span.end)),
        ),
    ];
    final row = await attachedDatabase.selectExpressions(columns).getSingle();
    return [for (final column in columns) row.read(column)!];
  }

  /// Every finished and skipped song that began between [from] and [before].
  Future<List<MemoryPlay>> playsBetween(PlayTuning rule, DateTime from, DateTime before) async {
    final query =
        selectOnly(
            playEvents,
          ).join([innerJoin(songs, songs.id.equalsExp(playEvents.songId), useColumns: false)])
          ..addColumns([
            playEvents.songId,
            playEvents.startedAt,
            playEvents.playedMs,
            songs.durationMs,
            songs.isMissing,
          ])
          ..where(_isStartedIn(playEvents.startedAt, from, before));
    return [
      for (final row in await query.get())
        (
          songId: row.read(playEvents.songId)!,
          startedAt: row.read(playEvents.startedAt)!,
          playedMs: row.read(playEvents.playedMs)!,
          isCounted:
              !row.read(songs.isMissing)! &&
              rule.counts(
                playedMs: row.read(playEvents.playedMs)!,
                durationMs: row.read(songs.durationMs)!,
              ),
        ),
    ];
  }

  /// The songs (whose file is here) whose first counted play ever began between [from] and [before],
  /// the first heard first (ties by song id). Plays before [earliest] are taken for a wrong clock.
  Future<List<int>> songIdsFirstPlayedBetween(
    PlayTuning rule,
    DateTime from,
    DateTime before, {
    required DateTime earliest,
  }) async {
    final earlier = alias(playEvents, 'earlier');
    final firstStarted = playEvents.startedAt.min();
    final query = _countedPlays(rule)
      ..addColumns([playEvents.songId, firstStarted])
      ..where(
        _isStartedIn(playEvents.startedAt, from, before) &
            notExistsQuery(
              selectOnly(earlier)
                ..addColumns([earlier.id])
                ..where(
                  earlier.songId.equalsExp(playEvents.songId) &
                      _isStartedIn(earlier.startedAt, earliest, from) &
                      _counts(rule, earlier.playedMs),
                ),
            ),
      )
      ..groupBy([_perSong])
      ..orderBy([OrderingTerm.asc(firstStarted), OrderingTerm.asc(playEvents.songId)]);
    return _songIds(await query.get());
  }

  /// The mark of all events that began between [from] and [before], now and after each change of it.
  Stream<PlaysMark> watchPlaysMark(DateTime from, DateTime before) {
    final count = playEvents.id.count();
    final lastId = playEvents.id.max();
    final query = selectOnly(playEvents)
      ..addColumns([count, lastId])
      ..where(_isStartedIn(playEvents.startedAt, from, before));
    return query
        .watchSingle()
        .map((row) => (count: row.read(count)!, lastId: row.read(lastId)))
        .distinct();
  }

  Expression<bool> _isStartedIn(Expression<DateTime> startedAt, DateTime from, DateTime before) =>
      startedAt.isBiggerOrEqualValue(from) & startedAt.isSmallerThanValue(before);
}
