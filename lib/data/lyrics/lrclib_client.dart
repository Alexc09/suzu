import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../clock.dart';
import 'deadline_isolate.dart';
import 'lrclib_record.dart';
import 'lyrics_config.dart';
import 'lyrics_http.dart';
import 'lyrics_models.dart';

/// What one LRCLIB lookup found, before parsing.
sealed class LrclibLookup {
  const LrclibLookup();
}

final class LrclibFound extends LrclibLookup {
  const LrclibFound(this.record);
  final LrclibRecord record;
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
/// First `/api/get` with title, artist, album and length (LRCLIB's exact match); when that
/// finds nothing, `/api/search` with title and artist and our own matching
/// ([bestSearchMatch]).
class LrclibClient {
  LrclibClient(
    this._http, {
    required this._config,
    required this._clock,
    Sleep? sleep,
    double Function()? random,
  }) : _sleep = sleep ?? Future<void>.delayed,
       _random = random ?? Random().nextDouble;

  final LyricsHttp _http;
  final LrclibConfig _config;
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
    final artist = track.artist.trim();
    if (title.isEmpty) return const LrclibNothing();
    if (artist.isNotEmpty) {
      final exact = await _getExact(track, title, artist);
      if (exact != null) return exact;
    }
    return _search(track, title, artist);
  }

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

  Future<LrclibLookup> _search(LyricsTrack track, String title, String artist) async {
    final answer = await _send(_config.searchPath, {
      'track_name': title,
      if (artist.isNotEmpty) 'artist_name': artist,
    });
    switch (answer) {
      case _NotAnswered(:final failure):
        return failure;
      case _Answered(response: LyricsHttpResponse(statusCode: 200, :final body)):
        final decoded = _decode(body);
        if (decoded is! List) {
          return const LrclibFailed(LyricsHttpFailure.unreachable, 'bad search answer');
        }
        final records = await _readRecords(decoded);
        final best = bestSearchMatch(
          records,
          track,
          maxDurationDifferenceSec: _config.searchMaxDurationDifferenceSec,
        );
        if (best == null) return const LrclibNothing();
        return best.hasLyrics
            ? LrclibFound(best)
            : LrclibNothing(isInstrumental: best.isInstrumental);
      case _Answered(response: LyricsHttpResponse(:final statusCode)):
        return LrclibFailed(LyricsHttpFailure.unreachable, 'search answered $statusCode');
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
