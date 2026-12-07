import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Everything about lyrics that may change without a code change, read once from
/// `assets/config/lyrics.json` (README next to it). The defaults below are the fallback: a
/// missing or bad value never stops the app; it falls back and is listed in
/// [LyricsConfigLoadResult.problems].
@immutable
class LyricsConfig {
  const LyricsConfig({
    this.lrclib = const LrclibConfig(),
    this.cache = const LyricsCacheConfig(),
    this.karaoke = const KaraokeConfig(),
    this.gaps = const LyricsGapConfig(),
  });

  static const String assetPath = 'assets/config/lyrics.json';
  static const int formatVersion = 1;

  final LrclibConfig lrclib;
  final LyricsCacheConfig cache;
  final KaraokeConfig karaoke;
  final LyricsGapConfig gaps;

  /// Parses [jsonText]. Never throws.
  static LyricsConfigLoadResult parse(String jsonText) {
    Object? decoded;
    try {
      decoded = jsonDecode(jsonText);
    } on FormatException catch (e) {
      return LyricsConfigLoadResult(const LyricsConfig(), [
        'not valid JSON: ${e.message}',
      ]);
    }
    if (decoded is! Map<String, Object?>) {
      return const LyricsConfigLoadResult(LyricsConfig(), [
        'top level is not an object',
      ]);
    }
    final problems = <String>[];
    final reader = _Reader(decoded, '', problems);
    final version = reader.integer('version', formatVersion, min: 1);
    if (version != formatVersion) {
      problems.add('version $version is not $formatVersion; using defaults');
      return LyricsConfigLoadResult(const LyricsConfig(), problems);
    }
    return LyricsConfigLoadResult(
      LyricsConfig(
        lrclib: LrclibConfig._read(reader.section('lrclib')),
        cache: LyricsCacheConfig._read(reader.section('cache')),
        karaoke: KaraokeConfig._read(reader.section('karaoke')),
        gaps: LyricsGapConfig._read(reader.section('gaps')),
      ),
      problems,
    );
  }
}

class LyricsConfigLoadResult {
  const LyricsConfigLoadResult(this.config, this.problems);
  final LyricsConfig config;

  /// One line per value that fell back to its default.
  final List<String> problems;
}

/// Reads the file from [bundle]. Never throws: a missing or bad file gives the defaults.
Future<LyricsConfig> loadLyricsConfig(AssetBundle bundle) async {
  String jsonText;
  try {
    jsonText = await bundle.loadString(LyricsConfig.assetPath);
  } on FlutterError catch (e) {
    debugPrint('${LyricsConfig.assetPath} not found, using defaults: ${e.message}');
    return const LyricsConfig();
  }
  final result = LyricsConfig.parse(jsonText);
  for (final problem in result.problems) {
    debugPrint('${LyricsConfig.assetPath}: $problem');
  }
  return result.config;
}

/// Facts about LRCLIB (https://lrclib.net/docs) and how politely we call it.
@immutable
class LrclibConfig {
  const LrclibConfig({
    this.baseUrl = 'https://lrclib.net',
    this.getPath = '/api/get',
    this.searchPath = '/api/search',
    this.userAgent = 'music_player 1.0.0 (open-source Android music player)',
    this.connectTimeoutMs = 8000,
    this.requestTimeoutMs = 15000,
    this.minGapBetweenRequestsMs = 500,
    this.retryAfterJitter = 0.3,
    this.longestRetryWaitSec = 10,
    this.maxDurationSec = 3600,
    this.searchMaxDurationDifferenceSec = 3,
    this.wordTimesDeadlineMs = 3000,
    this.wordTimesMaxDifferenceMs = 500,
    this.wordTimesMaxFarLinesShare = 0.2,
  });

  /// Must start with `https://`.
  final String baseUrl;
  final String getPath;
  final String searchPath;

  /// LRCLIB asks every client to name itself here. App name only: never personal data.
  final String userAgent;
  final int connectTimeoutMs;

  /// The whole request, from connect to the last byte of the answer.
  final int requestTimeoutMs;

  /// LRCLIB asks for 200–500 ms between requests, one at a time.
  final int minGapBetweenRequestsMs;

  /// Extra random wait on top of `Retry-After`, as a fraction of it (LRCLIB suggests up to 30%).
  final double retryAfterJitter;

  /// A `Retry-After` up to this long is waited out and the request sent once more; a longer one
  /// ends the lookup as "LRCLIB unreachable" and later lookups wait until it has passed.
  final int longestRetryWaitSec;

  /// `/api/get` takes a duration from 1 to this many seconds; longer songs are sent without one.
  final int maxDurationSec;

  /// A search result whose length differs from the song by more than this is not used.
  final int searchMaxDurationDifferenceSec;

  /// Reading the word times of one answer (all its records) stops after this long; the line
  /// times or plain lyrics are used instead.
  final int wordTimesDeadlineMs;

  /// A word-timed line is far off when it starts over this long from the nearest line in the
  /// same record's line-timed lyrics.
  final int wordTimesMaxDifferenceMs;

  /// Word times are not used when more than this share (0 to 1) of their lines is far off.
  final double wordTimesMaxFarLinesShare;

  static LrclibConfig _read(_Reader r) {
    const d = LrclibConfig();
    return LrclibConfig(
      baseUrl: r.httpsUrl('baseUrl', d.baseUrl),
      getPath: r.path('getPath', d.getPath),
      searchPath: r.path('searchPath', d.searchPath),
      userAgent: r.text('userAgent', d.userAgent),
      connectTimeoutMs: r.integer('connectTimeoutMs', d.connectTimeoutMs, min: 500, max: 120000),
      requestTimeoutMs: r.integer('requestTimeoutMs', d.requestTimeoutMs, min: 500, max: 300000),
      minGapBetweenRequestsMs: r.integer(
        'minGapBetweenRequestsMs',
        d.minGapBetweenRequestsMs,
        min: 0,
        max: 60000,
      ),
      retryAfterJitter: r.number('retryAfterJitter', d.retryAfterJitter, min: 0, max: 1),
      longestRetryWaitSec: r.integer(
        'longestRetryWaitSec',
        d.longestRetryWaitSec,
        min: 0,
        max: 600,
      ),
      maxDurationSec: r.integer('maxDurationSec', d.maxDurationSec, min: 1),
      searchMaxDurationDifferenceSec: r.integer(
        'searchMaxDurationDifferenceSec',
        d.searchMaxDurationDifferenceSec,
        min: 0,
        max: 600,
      ),
      wordTimesDeadlineMs: r.integer(
        'wordTimesDeadlineMs',
        d.wordTimesDeadlineMs,
        min: 100,
        max: 60000,
      ),
      wordTimesMaxDifferenceMs: r.integer(
        'wordTimesMaxDifferenceMs',
        d.wordTimesMaxDifferenceMs,
        min: 0,
        max: 60000,
      ),
      wordTimesMaxFarLinesShare: r.number(
        'wordTimesMaxFarLinesShare',
        d.wordTimesMaxFarLinesShare,
        min: 0,
        max: 1,
      ),
    );
  }
}

@immutable
class LyricsCacheConfig {
  const LyricsCacheConfig({this.notFoundRememberDays = 14});

  /// After LRCLIB had nothing, "Find lyrics online" answers "not found" without asking again
  /// for this many days ("Search again" always asks).
  final int notFoundRememberDays;

  static LyricsCacheConfig _read(_Reader r) => LyricsCacheConfig(
    notFoundRememberDays: r.integer(
      'notFoundRememberDays',
      const LyricsCacheConfig().notFoundRememberDays,
      min: 0,
      max: 3650,
    ),
  );
}

/// The lyrics view's timing (design: tonal-nowplaying.js, spec §6.18).
@immutable
class KaraokeConfig {
  const KaraokeConfig({
    this.seekLeadMs = 50,
    this.currentLineToleranceMs = 60,
    this.followPauseMs = 3500,
    this.currentLinePosition = 0.42,
  });

  /// A tapped line seeks to this long before its start.
  final int seekLeadMs;

  /// A line counts as current this long before its start, so a line seeked to with
  /// [seekLeadMs] is already current while paused. Keep it above [seekLeadMs].
  final int currentLineToleranceMs;

  /// After the user scrolls the lyrics, they stop following the song for this long.
  final int followPauseMs;

  /// The current line's centre sits at this fraction of the view's height.
  final double currentLinePosition;

  static KaraokeConfig _read(_Reader r) {
    const d = KaraokeConfig();
    return KaraokeConfig(
      seekLeadMs: r.integer('seekLeadMs', d.seekLeadMs, min: 0, max: 2000),
      currentLineToleranceMs: r.integer(
        'currentLineToleranceMs',
        d.currentLineToleranceMs,
        min: 0,
        max: 2000,
      ),
      followPauseMs: r.integer('followPauseMs', d.followPauseMs, min: 0, max: 60000),
      currentLinePosition: r.number('currentLinePosition', d.currentLinePosition, min: 0, max: 1),
    );
  }
}

/// When a pause in synced lyrics becomes an instrumental gap (three dots).
@immutable
class LyricsGapConfig {
  const LyricsGapConfig({this.minGapMs = 4000, this.introMinMs = 4000});

  /// An empty LRC line, or the silence after a line whose end is known (word timings), becomes
  /// a gap when it lasts at least this long. Shorter ones are left out.
  final int minGapMs;

  /// When the first line starts at least this late, the song's start is shown as a gap.
  final int introMinMs;

  static LyricsGapConfig _read(_Reader r) {
    const d = LyricsGapConfig();
    return LyricsGapConfig(
      minGapMs: r.integer('minGapMs', d.minGapMs, min: 0, max: 600000),
      introMinMs: r.integer('introMinMs', d.introMinMs, min: 0, max: 600000),
    );
  }
}

class _Reader {
  _Reader(this._map, this._prefix, this._problems);

  final Map<String, Object?> _map;
  final String _prefix;
  final List<String> _problems;

  _Reader section(String key) {
    final value = _map[key];
    if (value is Map<String, Object?>) return _Reader(value, '$_prefix$key.', _problems);
    _problems.add('$_prefix$key is missing or not an object');
    return _Reader(const {}, '$_prefix$key.', _problems);
  }

  int integer(String key, int fallback, {int? min, int? max}) {
    final value = _map[key];
    if (value is int && _inRange(value, min, max)) return value;
    return _fallBack(key, value, fallback, min: min, max: max);
  }

  double number(String key, double fallback, {double? min, double? max}) {
    final value = _map[key];
    if (value is num && _inRange(value, min, max)) return value.toDouble();
    return _fallBack(key, value, fallback, min: min, max: max);
  }

  String text(String key, String fallback) {
    final value = _map[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return _fallBack(key, value, fallback);
  }

  /// An absolute https URL without a trailing slash (HTTPS only, CODING_STANDARDS §12).
  String httpsUrl(String key, String fallback) {
    final value = _map[key];
    final uri = value is String ? Uri.tryParse(value.trim()) : null;
    if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty) {
      final url = value as String;
      return url.trim().replaceFirst(RegExp(r'/+$'), '');
    }
    return _fallBack(key, value, fallback);
  }

  /// A URL path starting with `/`.
  String path(String key, String fallback) {
    final value = _map[key];
    if (value is String && value.startsWith('/') && !value.contains(' ')) return value;
    return _fallBack(key, value, fallback);
  }

  bool _inRange(num value, num? min, num? max) =>
      (min == null || value >= min) && (max == null || value <= max);

  T _fallBack<T>(String key, Object? value, T fallback, {num? min, num? max}) {
    final range = (min != null || max != null) ? ' (allowed ${min ?? '-∞'}..${max ?? '∞'})' : '';
    _problems.add('$_prefix$key = $value is not valid$range; using $fallback');
    return fallback;
  }
}
