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
import 'title_match.dart';
import 'title_parts.dart';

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
  Future<LrclibLookup> lookUp(LyricsTrack track) => _oneAtATime(() => _lookUp(track));

  Future<LrclibLookup> _lookUp(LyricsTrack track) async {
    final title = track.title.trim();
    final artist = isUnknownArtist(track.artist) ? '' : track.artist.trim();
    if (title.isEmpty) return const LrclibNothing();
    final readings = readingsOf(title, _titles, folder: track.album);
    final parts = readings.first;
    var requestsLeft = _config.maxRequestsPerLookup;
    if (artist.isNotEmpty) {
      requestsLeft--;
      final exact = await _getExact(track, title, artist);
      if (exact != null) return _unlessInstrumental(exact, parts);
    }
    final searches = withoutRepeats([
      if (artist.isNotEmpty) {'track_name': title, 'artist_name': artist},
      for (final reading in readings)
        ...searchesFor(
          reading,
          artist: cleanArtist(artist, _titles),
          folder: folderKey(track.album, _titles),
        ),
    ]);
    for (final search in searches.take(requestsLeft)) {
      final found = await _search(track, search, readings, artist);
      if (found != null) return _unlessInstrumental(found, parts);
      // Nobody sings in it: other readings of the title would only find the sung song.
      if (parts.isInstrumental) break;
    }
    return const LrclibNothing();
  }

  /// "Song (Instrumental)" must not get the words of "Song".
  LrclibLookup _unlessInstrumental(LrclibLookup lookup, TitleParts title) =>
      lookup is LrclibFound && title.isInstrumental ? const LrclibNothing() : lookup;

  /// The `/api/get` answer, or null when the search should be tried.
  Future<LrclibLookup?> _getExact(LyricsTrack track, String title, String artist) async {
    final album = track.album.trim();
    final durationSec = (track.durationMs / 1000).round();
    final answer = await _send(_config.getPath, {
      'track_name': title,
      'artist_name': artist,
      if (album.isNotEmpty) 'album_name': album,
      if (durationSec >= 1 && durationSec <= _config.maxDurationSec) 'duration': '$durationSec',
    });
    switch (answer) {
      case _NotAnswered(:final failure):
        return failure;
      case _Answered(response: LyricsHttpResponse(statusCode: 200, :final body)):
        final record = (await _readRecords([_decode(body)])).firstOrNull;
        if (record == null) return const LrclibFailed(LyricsHttpFailure.unreachable, 'bad record');
        if (record.isInstrumental) return const LrclibNothing(isInstrumental: true);
        return record.hasLyrics ? LrclibFound(record) : null;
      // 404: no record; 400: LRCLIB refused our fields (an odd title). Searching may still find it.
      case _Answered(response: LyricsHttpResponse(statusCode: 404 || 400)):
        return null;
      case _Answered(response: LyricsHttpResponse(:final statusCode)):
        return LrclibFailed(LyricsHttpFailure.unreachable, 'get answered $statusCode');
    }
  }

  /// What the `/api/search` answer to [query] holds for the song, or null when nothing fits.
  Future<LrclibLookup?> _search(
    LyricsTrack track,
    Map<String, String> query,
    List<TitleParts> readings,
    String artist,
  ) async {
    final answer = await _send(_config.searchPath, query);
    switch (answer) {
      case _NotAnswered(:final failure):
        return failure;
      case _Answered(response: LyricsHttpResponse(statusCode: 200, :final body)):
        final decoded = _decode(body);
        if (decoded is! List) {
          return const LrclibFailed(LyricsHttpFailure.unreachable, 'bad search answer');
        }
        return _pick(await _readRecords(decoded), track, readings, artist);
      case _Answered(response: LyricsHttpResponse(:final statusCode)):
        return LrclibFailed(LyricsHttpFailure.unreachable, 'search answered $statusCode');
    }
  }

  LrclibLookup? _pick(
    List<LrclibRecord> records,
    LyricsTrack track,
    List<TitleParts> readings,
    String artist,
  ) {
    final maxTimedGapSec = _config.searchMaxDurationDifferenceSec;
    final tagged = artist.isEmpty
        ? null
        : bestSearchMatch(records, track, maxDurationDifferenceSec: maxTimedGapSec);
    final best = tagged != null
        ? (record: tagged, timesFit: true)
        : readings
              .map(
                (title) => bestTitleMatch(
                  records,
                  title,
                  artist: artist,
                  folder: folderKey(track.album, _titles),
                  durationMs: track.durationMs,
                  maxTimedGapSec: maxTimedGapSec,
                  config: _titles,
                ),
              )
              .nonNulls
              .firstOrNull;
    if (best == null) return null;
    return best.record.hasLyrics
        ? LrclibFound(best.record, timesFit: best.timesFit)
        : LrclibNothing(isInstrumental: best.record.isInstrumental);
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
    return withWordTimes ?? _recordsWithoutLyricsfiles(items);
  }

  /// One GET, with the waits LRCLIB asks for.
  Future<_SendResult> _send(String path, Map<String, String> query) async {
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
      final retryAfterSec = response.retryAfterSec ??
          (response.statusCode == 503 ? 1 : _config.longestRetryWaitSec);
      final jitteredMs = retryAfterSec * 1000 * (1 + _config.retryAfterJitter * _random());
      _blockedUntil = _clock().add(Duration(milliseconds: jitteredMs.ceil()));
      final canRetry = attempt == 0 && response.retryAfterSec != null &&
          retryAfterSec <= _config.longestRetryWaitSec;
      if (!canRetry) {
        return _NotAnswered(
          LrclibFailed(LyricsHttpFailure.unreachable, 'answered ${response.statusCode}'),
        );
      }
    }
  }

  Duration get _longestWait => Duration(
    milliseconds:
        (_config.longestRetryWaitSec * 1000 * (1 + _config.retryAfterJitter)).ceil(),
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

List<LrclibRecord> _recordsWithoutLyricsfiles(List<Object?> items) => [
  for (final item in items) ?LrclibRecord.fromJson(item, readsLyricsfile: false),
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
  final LrclibFailed failure;
}
