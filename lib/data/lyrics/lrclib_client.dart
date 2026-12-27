import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../../core/format/artist_name.dart';
import '../clock.dart';
import 'deadline_isolate.dart';
import 'lrclib_record.dart';
import 'lyrics_config.dart';
import 'lyrics_http.dart';
import 'lyrics_models.dart';
import 'refused_lyrics.dart';
import 'song_judge.dart';
import 'title_match.dart';
import 'title_parts.dart';
import 'title_readings.dart';

/// What one LRCLIB lookup found, before parsing.
sealed class LrclibLookup {
  const LrclibLookup();
}

final class LrclibFound extends LrclibLookup {
  const LrclibFound(this.record, {this.timesFit = true});
  final LrclibRecord record;

  /// False for the right song in another length (a video with an intro): its text is right, its
  /// times are not.
  final bool timesFit;
}

final class LrclibNothing extends LrclibLookup {
  const LrclibNothing({this.isInstrumental = false});
  final bool isInstrumental;
}

final class LrclibFailed extends LrclibLookup {
  const LrclibFailed(this.failure, this.reason);
  final LyricsHttpFailure failure;
  final String reason;
}

/// The user turned online lyrics off while the lookup ran.
final class LrclibTurnedOff extends LrclibLookup {
  const LrclibTurnedOff();
}

typedef Sleep = Future<void> Function(Duration duration);

/// Looks lyrics up on LRCLIB (https://lrclib.net/docs), politely:
/// - one request at a time, and at least [LrclibConfig.minGapBetweenRequestsMs] between them;
/// - a 429 or 503 answer's `Retry-After` is honoured (plus random jitter): a short wait is
///   waited out and the request sent once more; a long one ends the lookup, and later lookups
///   send nothing until it has passed;
/// - the User-Agent names the app only.
///
/// With an artist tag, first `/api/get` with title, artist, album and length (LRCLIB's exact
/// match), then `/api/search` with title and artist and our own matching ([bestSearchMatch]).
/// When that finds nothing, or without an artist, the title is taken apart ([splitTitle]) and a
/// few searches for the names in it follow ([searchesFor], [bestTitleMatch]), at most
/// [LrclibConfig.maxRequestsPerLookup] requests in all.
class LrclibClient {
  LrclibClient(
    this._http, {
    required this._config,
    this._titles = const LyricsTitlesConfig(),
    required this._clock,
    Sleep? sleep,
    double Function()? random,
  }) : _sleep = sleep ?? Future<void>.delayed,
       _random = random ?? Random().nextDouble;

  final LyricsHttp _http;
  final LrclibConfig _config;
  final LyricsTitlesConfig _titles;
  final Clock _clock;
  final Sleep _sleep;
  final double Function() _random;

  Future<void> _queueTail = Future.value();
  DateTime? _lastRequestEndedAt;
  DateTime? _blockedUntil;

  /// Looks up [track]. Never throws for network or server trouble: that is [LrclibFailed].
  /// [isAllowed] is asked before every request; once it says no, nothing more is sent. Records with
  /// [refused] lyrics are passed over, as if LRCLIB did not have them.
  Future<LrclibLookup> lookUp(
    LyricsTrack track, {
    required Future<bool> Function() isAllowed,
    List<RefusedLyrics> refused = const [],
  }) => _oneAtATime(() => _lookUp(_withShortNames(track), isAllowed, refused));

  static LyricsTrack _withShortNames(LyricsTrack track) => LyricsTrack(
    songId: track.songId,
    mediaStoreId: track.mediaStoreId,
    path: track.path,
    title: shortenedName(track.title),
    artist: shortenedName(track.artist),
    album: shortenedName(track.album),
    durationMs: track.durationMs,
  );

  Future<LrclibLookup> _lookUp(
    LyricsTrack track,
    Future<bool> Function() isAllowed,
    List<RefusedLyrics> refused,
  ) async {
    final title = track.title.trim();
    final artist = isUnknownArtist(track.artist) ? '' : track.artist.trim();
    if (title.isEmpty) return const LrclibNothing();
    final readings = readingsOf(
      title,
      _titles,
      folder: track.album,
      tagged: artistNames(artist, _titles),
    );
    final parts = readings.first.parts;
    var requestsLeft = _config.maxRequestsPerLookup;
    if (artist.isNotEmpty) {
      requestsLeft--;
      final exact = await _getExact(track, title, artist, isAllowed, refused);
      if (exact != null) return _unlessInstrumental(exact, parts);
    }
    final folder = track.isAlbumFromFolder ? null : folderKey(track.album, _titles);
    final searches = withoutRepeats([
      if (artist.isNotEmpty) {'track_name': title, 'artist_name': artist},
      for (final reading in readings)
        ...searchesFor(
          reading.parts,
          artist: cleanArtist(artist, _titles),
          folder: folder,
        ).take(reading.maxSearches ?? _config.maxRequestsPerLookup),
    ]);
    final judge = SongJudge(
      track: track,
      artist: artist,
      readings: readings,
      maxTimedGapSec: _config.searchMaxDurationDifferenceSec,
      config: _titles,
    );
    for (final search in searches.take(requestsLeft)) {
      final answer = await _search(search, isAllowed);
      if (answer.failure case final failure?) return failure;
      final best = judge.pick([
        for (final record in answer.records)
          if (!RefusedLyrics.isIn(record, refused)) record,
      ]);
      if (best != null) {
        return best.record.isInstrumental
            ? const LrclibNothing(isInstrumental: true)
            : _unlessInstrumental(LrclibFound(best.record, timesFit: best.timesFit), parts);
      }
      // Nobody sings in it: other readings of the title would only find the sung song.
      if (parts.isInstrumental) break;
    }
    return LrclibNothing(isInstrumental: judge.isMaybeInstrumental);
  }

  /// "Song (Instrumental)" must not get the words of "Song".
  LrclibLookup _unlessInstrumental(LrclibLookup lookup, TitleParts title) =>
      lookup is LrclibFound && title.isInstrumental ? const LrclibNothing() : lookup;

  /// The `/api/get` answer, or null when the search should be tried.
  Future<LrclibLookup?> _getExact(
    LyricsTrack track,
    String title,
    String artist,
    Future<bool> Function() isAllowed,
    List<RefusedLyrics> refused,
  ) async {
    final album = track.isAlbumFromFolder ? '' : track.album.trim();
    final durationSec = (track.durationMs / 1000).round();
    final answer = await _send(_config.getPath, {
      'track_name': title,
      'artist_name': artist,
      if (album.isNotEmpty) 'album_name': album,
      if (durationSec >= 1 && durationSec <= _config.maxDurationSec) 'duration': '$durationSec',
    }, isAllowed);
    switch (answer) {
      case _NotAnswered(:final failure):
        return failure;
      case _Answered(response: LyricsHttpResponse(statusCode: 200, :final body)):
        final record = (await _readRecords([_decode(body)])).firstOrNull;
        if (record == null) return const LrclibFailed(LyricsHttpFailure.unreachable, 'bad record');
        if (record.isInstrumental) return const LrclibNothing(isInstrumental: true);
        return record.hasLyrics && !RefusedLyrics.isIn(record, refused)
            ? LrclibFound(record)
            : null;
      // 404: no record; 400: LRCLIB refused our fields (an odd title). Searching may still find it.
      case _Answered(response: LyricsHttpResponse(statusCode: 404 || 400)):
        return null;
      case _Answered(response: LyricsHttpResponse(:final statusCode)):
        return LrclibFailed(LyricsHttpFailure.unreachable, 'get answered $statusCode');
    }
  }

  /// The records in the `/api/search` answer to [query], or why there are none.
  Future<({List<LrclibRecord> records, LrclibLookup? failure})> _search(
    Map<String, String> query,
    Future<bool> Function() isAllowed,
  ) async {
    final answer = await _send(_config.searchPath, query, isAllowed);
    switch (answer) {
      case _NotAnswered(:final failure):
        return (records: const <LrclibRecord>[], failure: failure);
      case _Answered(response: LyricsHttpResponse(statusCode: 200, :final body)):
        final decoded = _decode(body);
        return decoded is List
            ? (records: await _readRecords(decoded), failure: null)
            : (
                records: const <LrclibRecord>[],
                failure: const LrclibFailed(LyricsHttpFailure.unreachable, 'bad search answer'),
              );
      case _Answered(response: LyricsHttpResponse(:final statusCode)):
        return (
          records: const <LrclibRecord>[],
          failure: LrclibFailed(LyricsHttpFailure.unreachable, 'search answered $statusCode'),
        );
    }
  }

  /// The records in [items], broken ones left out. Lyricsfiles (YAML) are converted in the
  /// background and with a deadline: anyone can publish one, and a hostile one would otherwise
  /// block this and every later lookup. Past the deadline the records keep their other lyrics.
  Future<List<LrclibRecord>> _readRecords(List<Object?> items) async {
    final withWordTimes = items.any(LrclibRecord.hasLyricsfileToConvert)
        ? await runInIsolateWithDeadline(
            _readingLyricsfiles(items, _config),
            deadline: Duration(milliseconds: _config.wordTimesDeadlineMs),
          )
        : null;
    return withWordTimes ?? _recordsWithoutLyricsfiles(items, _config);
  }

  /// One GET, with the waits LRCLIB asks for.
  Future<_SendResult> _send(
    String path,
    Map<String, String> query,
    Future<bool> Function() isAllowed,
  ) async {
    final uri = Uri.parse('${_config.baseUrl}$path').replace(queryParameters: query);
    for (var attempt = 0; ; attempt++) {
      final blockedFor = _remaining(_blockedUntil);
      if (blockedFor > _longestWait) {
        return const _NotAnswered(LrclibFailed(LyricsHttpFailure.unreachable, 'rate limited'));
      }
      final gapLeft = _remaining(
        _lastRequestEndedAt?.add(Duration(milliseconds: _config.minGapBetweenRequestsMs)),
      );
      final wait = blockedFor > gapLeft ? blockedFor : gapLeft;
      if (wait > Duration.zero) await _sleep(wait);
      if (!await isAllowed()) return const _NotAnswered(LrclibTurnedOff());

      final LyricsHttpResponse response;
      try {
        response = await _http.get(
          uri,
          headers: {'User-Agent': _config.userAgent},
          timeout: Duration(milliseconds: _config.requestTimeoutMs),
        );
      } on LyricsHttpException catch (e) {
        return _NotAnswered(LrclibFailed(e.failure, e.message));
      } finally {
        _lastRequestEndedAt = _clock();
      }

      final isAskedToWait = response.statusCode == 429 || response.statusCode == 503;
      if (!isAskedToWait) return _Answered(response);
      final retryAfterSec =
          response.retryAfterSec ?? (response.statusCode == 503 ? 1 : _config.longestRetryWaitSec);
      final jitteredMs = retryAfterSec * 1000 * (1 + _config.retryAfterJitter * _random());
      _blockedUntil = _clock().add(Duration(milliseconds: jitteredMs.ceil()));
      final canRetry =
          attempt == 0 &&
          response.retryAfterSec != null &&
          retryAfterSec <= _config.longestRetryWaitSec;
      if (!canRetry) {
        return _NotAnswered(
          LrclibFailed(LyricsHttpFailure.unreachable, 'answered ${response.statusCode}'),
        );
      }
    }
  }

  Duration get _longestWait => Duration(
    milliseconds: (_config.longestRetryWaitSec * 1000 * (1 + _config.retryAfterJitter)).ceil(),
  );

  Duration _remaining(DateTime? until) {
    if (until == null) return Duration.zero;
    final left = until.difference(_clock());
    return left.isNegative ? Duration.zero : left;
  }

  Object? _decode(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null; // The caller reports a broken answer.
    }
  }

  Future<T> _oneAtATime<T>(Future<T> Function() job) {
    final previous = _queueTail;
    final done = Completer<void>();
    _queueTail = done.future;
    return previous.then((_) => job()).whenComplete(done.complete);
  }
}

List<LrclibRecord> _recordsWithoutLyricsfiles(List<Object?> items, LrclibConfig config) => [
  for (final item in items) ?LrclibRecord.fromJson(item, readsLyricsfile: false, config: config),
];

/// Top-level, so the isolate gets only [items] and [config], not the client.
List<LrclibRecord> Function() _readingLyricsfiles(List<Object?> items, LrclibConfig config) =>
    () => [for (final item in items) ?LrclibRecord.fromJson(item, config: config)];

sealed class _SendResult {
  const _SendResult();
}

final class _Answered extends _SendResult {
  const _Answered(this.response);
  final LyricsHttpResponse response;
}

final class _NotAnswered extends _SendResult {
  const _NotAnswered(this.failure);
  final LrclibLookup failure;
}
