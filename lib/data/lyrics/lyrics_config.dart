import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../logic/search_fold.dart';

/// Everything about lyrics that may change without a code change, read once from
/// `assets/config/lyrics.json` (README next to it). The defaults below are the fallback: a
/// missing or bad value never stops the app; it falls back and is listed in
/// [LyricsConfigLoadResult.problems].
@immutable
class LyricsConfig {
  const LyricsConfig({
    this.lrclib = const LrclibConfig(),
    this.titles = const LyricsTitlesConfig(),
    this.cache = const LyricsCacheConfig(),
    this.karaoke = const KaraokeConfig(),
    this.gaps = const LyricsGapConfig(),
  });

  static const String assetPath = 'assets/config/lyrics.json';
  static const int formatVersion = 1;

  final LrclibConfig lrclib;
  final LyricsTitlesConfig titles;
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
        titles: LyricsTitlesConfig._read(reader.section('titles')),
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
    this.maxRequestsPerLookup = 4,
    this.wordTimesDeadlineMs = 3000,
    this.wordTimesMaxDifferenceMs = 500,
    this.wordTimesMaxFarLinesShare = 0.2,
    this.creditLabels = const {'artist', 'album', 'title'},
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

  /// One lookup sends at most this many requests; it stops at the first good match.
  final int maxRequestsPerLookup;

  /// Reading the word times of one answer (all its records) stops after this long; the line
  /// times or plain lyrics are used instead.
  final int wordTimesDeadlineMs;

  /// A word-timed line is far off when it starts over this long from the nearest line in the
  /// same record's line-timed lyrics.
  final int wordTimesMaxDifferenceMs;

  /// Word times are not used when more than this share (0 to 1) of their lines is far off.
  final double wordTimesMaxFarLinesShare;

  /// What stands before a colon in lines that only say who made a song ("Artist: …"), lower case.
  /// A text with nothing else is no lyrics.
  final Set<String> creditLabels;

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
      maxRequestsPerLookup: r.integer('maxRequestsPerLookup', d.maxRequestsPerLookup, min: 1, max: 10),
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
      creditLabels: r.texts('creditLabels', d.creditLabels),
    );
  }
}

/// How titles from videos ("Artist - Song (Official Video)") are read and compared
/// (`title_parts.dart`, `title_match.dart`). Words are compared folded (`nameKey`): lower case,
/// no accents, punctuation as spaces.
@immutable
class LyricsTitlesConfig {
  const LyricsTitlesConfig({
    this.maxDurationDifferenceSec = 90,
    this.nameAloneMinWeight = 10,
    this.nameAloneMinAgreement = 0.6,
    this.sameLengthMinAgreement = 0.8,
    this.closeLengthSec = 1.5,
    this.closeLengthMinRecords = 3,
    this.sameWordsMinShare = 0.6,
    this.asianLetterWeight = 3,
    this.partNameMinWeight = 3,
    this.originNameMinWeight = 6,
    this.noiseWords = const {},
    this.noisePhrases = const {},
    this.featuringWords = const {'feat', 'ft', 'featuring'},
    this.channelEndings = const {},
    this.contextWords = const {},
    this.bracketContextWords = const {},
    this.folderWords = const {'music'},
    this.folderNameMinWeight = 4,
    this.instrumentalMarks = const {'instrumental'},
    this.instrumentalAsides = const {'karaoke'},
    this.instrumentalBrackets = const {'piano'},
    this.languageVersions = const [],
  });

  /// A record with the right song and artist may differ this much in length; its text is then
  /// shown without times.
  final int maxDurationDifferenceSec;

  /// A song name without any artist is enough only from this many Latin letters.
  final int nameAloneMinWeight;

  /// ... and only when this share (0 to 1) of the records with that name are the same song.
  final double nameAloneMinAgreement;

  /// ... and when this share of those that also have the song's length are.
  final double sameLengthMinAgreement;

  /// With less to go by (a short name, or an artist in another script) a record's length may differ
  /// only this much.
  final double closeLengthSec;

  /// A short song name without any artist needs this many records of one song that close.
  final int closeLengthMinRecords;

  /// Two records are the same song when they share this much (0 to 1) of the shorter one's words.
  final double sameWordsMinShare;

  /// One Asian letter says as much as this many Latin ones.
  final int asianLetterWeight;

  /// An artist or film name shorter than this must be equal, not just part of a longer one.
  final int partNameMinWeight;

  /// A film name in a title is enough only from this many Latin letters.
  final int originNameMinWeight;

  /// Brackets that hold only these words (and numbers) are dropped.
  final Set<String> noiseWords;

  /// Dropped at the start and end of a name.
  final Set<String> noisePhrases;

  /// Start a list of guests, which is dropped.
  final Set<String> featuringWords;

  /// What YouTube adds to an artist's channel name, lower case.
  final Set<String> channelEndings;

  /// Mark a name as a film, game or series.
  final Set<String> contextWords;

  /// The same, but only in brackets: "(From Film)"; "Letter from Home" is a song.
  final Set<String> bracketContextWords;

  /// Folder names made only of these (and [noiseWords]) say nothing about a song.
  final Set<String> folderWords;

  /// Nor do folder names shorter than this many Latin letters.
  final int folderNameMinWeight;

  /// A title with one of these has no singing: no lyrics are shown.
  final Set<String> instrumentalMarks;

  /// The same, but only in brackets or after a dash: "Song (Karaoke)"; "Karaoke Night" is a song.
  final Set<String> instrumentalAsides;

  /// The same when they are all a bracket holds: "Song (Piano)", not "Song (Piano Version)",
  /// which is often sung.
  final Set<String> instrumentalBrackets;

  /// Per language, how titles name a version sung in it. Such a song only matches a record with
  /// the same mark, and one without only records without.
  final List<Set<String>> languageVersions;

  static LyricsTitlesConfig _read(_Reader r) {
    const d = LyricsTitlesConfig();
    return LyricsTitlesConfig(
      maxDurationDifferenceSec: r.integer(
        'maxDurationDifferenceSec',
        d.maxDurationDifferenceSec,
        min: 0,
        max: 3600,
      ),
      nameAloneMinWeight: r.integer('nameAloneMinWeight', d.nameAloneMinWeight, min: 1, max: 100),
      nameAloneMinAgreement: r.number(
        'nameAloneMinAgreement',
        d.nameAloneMinAgreement,
        min: 0,
        max: 1,
      ),
      sameLengthMinAgreement: r.number(
        'sameLengthMinAgreement',
        d.sameLengthMinAgreement,
        min: 0,
        max: 1,
      ),
      closeLengthSec: r.number('closeLengthSec', d.closeLengthSec, min: 0, max: 60),
      closeLengthMinRecords: r.integer(
        'closeLengthMinRecords',
        d.closeLengthMinRecords,
        min: 1,
        max: 20,
      ),
      sameWordsMinShare: r.number('sameWordsMinShare', d.sameWordsMinShare, min: 0, max: 1),
      asianLetterWeight: r.integer('asianLetterWeight', d.asianLetterWeight, min: 1, max: 10),
      partNameMinWeight: r.integer('partNameMinWeight', d.partNameMinWeight, min: 1, max: 100),
      originNameMinWeight: r.integer(
        'originNameMinWeight',
        d.originNameMinWeight,
        min: 1,
        max: 100,
      ),
      noiseWords: r.words('noiseWords', d.noiseWords),
      noisePhrases: r.words('noisePhrases', d.noisePhrases),
      featuringWords: r.texts('featuringWords', d.featuringWords),
      channelEndings: r.texts('channelEndings', d.channelEndings),
      contextWords: r.words('contextWords', d.contextWords),
      bracketContextWords: r.words('bracketContextWords', d.bracketContextWords),
      folderWords: r.words('folderWords', d.folderWords),
      folderNameMinWeight: r.integer(
        'folderNameMinWeight',
        d.folderNameMinWeight,
        min: 1,
        max: 100,
      ),
      instrumentalMarks: r.words('instrumentalMarks', d.instrumentalMarks),
      instrumentalAsides: r.words('instrumentalAsides', d.instrumentalAsides),
      instrumentalBrackets: r.words('instrumentalBrackets', d.instrumentalBrackets),
      languageVersions: r.wordGroups('languageVersions', d.languageVersions),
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

  /// A non-empty list of non-empty texts, as written.
  Set<String> texts(String key, Set<String> fallback) =>
      _wordSet(_map[key]) ?? _fallBack(key, _map[key], fallback);

  /// The same, folded as titles are when compared.
  Set<String> words(String key, Set<String> fallback) => texts(key, fallback).map(_fold).toSet();

  List<Set<String>> wordGroups(String key, List<Set<String>> fallback) {
    final value = _map[key];
    if (value is! List<Object?>) return _fallBack(key, value, fallback);
    final groups = [for (final group in value) ?_wordSet(group)?.map(_fold).toSet()];
    return groups.length == value.length ? groups : _fallBack(key, value, fallback);
  }

  static String _fold(String word) => foldForMatching(word).text;

  static Set<String>? _wordSet(Object? value) {
    if (value is! List<Object?> || value.isEmpty) return null;
    final words = {for (final word in value) if (word is String && word.trim().isNotEmpty) word};
    return words.length == value.length ? words : null;
  }

  bool _inRange(num value, num? min, num? max) =>
      (min == null || value >= min) && (max == null || value <= max);

  T _fallBack<T>(String key, Object? value, T fallback, {num? min, num? max}) {
    final range = (min != null || max != null) ? ' (allowed ${min ?? '-∞'}..${max ?? '∞'})' : '';
    _problems.add('$_prefix$key = $value is not valid$range; using $fallback');
    return fallback;
  }
}
