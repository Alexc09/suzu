import 'dart:convert';

/// Tunable numbers for the AI features, read once at start from
/// `assets/config/tuning.json` (README next to it).
///
/// The defaults below are the safe fallback: a missing or bad value never
/// stops the app; it falls back to its default and is listed in
/// [TuningLoadResult.problems].
class Tuning {
  const Tuning({
    this.moreLikeThis = const MoreLikeThisTuning(),
    this.mixes = const MixTuning(),
    this.labels = const LabelTuning(),
  });

  /// The asset path of the editable file.
  static const String assetPath = 'assets/config/tuning.json';

  /// The format version this code reads.
  static const int formatVersion = 1;

  final MoreLikeThisTuning moreLikeThis;
  final MixTuning mixes;
  final LabelTuning labels;

  /// Parses [jsonText]. Never throws: bad parts fall back to defaults.
  static TuningLoadResult parse(String jsonText) {
    final problems = <String>[];
    Object? decoded;
    try {
      decoded = jsonDecode(jsonText);
    } on FormatException catch (e) {
      return TuningLoadResult(const Tuning(), ['not valid JSON: ${e.message}']);
    }
    if (decoded is! Map<String, Object?>) {
      return const TuningLoadResult(Tuning(), ['top level is not an object']);
    }
    final reader = _Reader(decoded, '', problems);
    final version = reader.integer('version', formatVersion, min: 1);
    if (version != formatVersion) {
      problems.add('version $version is not $formatVersion; using defaults');
      return TuningLoadResult(const Tuning(), problems);
    }
    final tuning = Tuning(
      moreLikeThis: MoreLikeThisTuning._read(reader.section('moreLikeThis')),
      mixes: MixTuning._read(reader.section('mixes')),
      labels: LabelTuning._read(reader.section('labels')),
    );
    return TuningLoadResult(tuning, problems);
  }
}

class TuningLoadResult {
  const TuningLoadResult(this.tuning, this.problems);
  final Tuning tuning;

  /// One line per value that fell back to its default.
  final List<String> problems;
}

/// "Play more like this" queue.
class MoreLikeThisTuning {
  const MoreLikeThisTuning({
    this.seedWeight = 0.5,
    this.lastSongWeight = 0.5,
    this.randomness = 0.02,
    this.recentlyPlayedSongCount = 30,
  });

  factory MoreLikeThisTuning._read(_Reader r) {
    const d = MoreLikeThisTuning();
    return MoreLikeThisTuning(
      seedWeight: r.number('seedWeight', d.seedWeight, min: 0, max: 1),
      lastSongWeight:
          r.number('lastSongWeight', d.lastSongWeight, min: 0, max: 1),
      randomness: r.number('randomness', d.randomness, min: 0, max: 1),
      recentlyPlayedSongCount: r.integer(
          'recentlyPlayedSongCount', d.recentlyPlayedSongCount,
          min: 0, max: 10000),
    );
  }

  /// Weight of the similarity to the song the queue started from.
  final double seedWeight;

  /// Weight of the similarity to the last song in the queue.
  final double lastSongWeight;

  /// Largest random amount added to a score (0 = no randomness).
  final double randomness;

  /// The queue skips this many most recently played songs.
  final int recentlyPlayedSongCount;
}

/// Sound mixes and the Home pick.
class MixTuning {
  const MixTuning({
    this.mixCount = 8,
    this.randomSeed = 0,
    this.iterations = 50,
    this.exampleSongCount = 3,
    this.maxExampleSeconds = 600,
    this.duplicateSimilarity = 0.97,
    this.medleyWords = const ['medley'],
    this.calmEnergyBelow = 0.0,
    this.homeMixCount = 2,
    this.recentSongsForCloseness = 5,
    this.lateNightStartHour = 22,
    this.lateNightEndHour = 6,
    this.lateNightCalmBonus = 0.1,
    this.lateNightEnergeticPenalty = 0.1,
    this.shownYesterdayPenalty = 0.15,
  });

  factory MixTuning._read(_Reader r) {
    const d = MixTuning();
    return MixTuning(
      mixCount: r.integer('mixCount', d.mixCount, min: 1, max: 100),
      randomSeed: r.integer('randomSeed', d.randomSeed, min: 0),
      iterations: r.integer('iterations', d.iterations, min: 1, max: 1000),
      exampleSongCount:
          r.integer('exampleSongCount', d.exampleSongCount, min: 1, max: 10),
      maxExampleSeconds:
          r.integer('maxExampleSeconds', d.maxExampleSeconds, min: 1),
      duplicateSimilarity: r.number(
          'duplicateSimilarity', d.duplicateSimilarity,
          min: 0, max: 1),
      medleyWords: r.words('medleyWords', d.medleyWords),
      calmEnergyBelow:
          r.number('calmEnergyBelow', d.calmEnergyBelow, min: -1, max: 1),
      homeMixCount: r.integer('homeMixCount', d.homeMixCount, min: 0, max: 20),
      recentSongsForCloseness: r.integer(
          'recentSongsForCloseness', d.recentSongsForCloseness,
          min: 1, max: 100),
      lateNightStartHour:
          r.integer('lateNightStartHour', d.lateNightStartHour, min: 0, max: 23),
      lateNightEndHour:
          r.integer('lateNightEndHour', d.lateNightEndHour, min: 0, max: 23),
      lateNightCalmBonus:
          r.number('lateNightCalmBonus', d.lateNightCalmBonus, min: 0, max: 1),
      lateNightEnergeticPenalty: r.number(
          'lateNightEnergeticPenalty', d.lateNightEnergeticPenalty,
          min: 0, max: 1),
      shownYesterdayPenalty: r.number(
          'shownYesterdayPenalty', d.shownYesterdayPenalty,
          min: 0, max: 1),
    );
  }

  /// k in k-means: how many mixes the library is split into.
  final int mixCount;

  /// Seed of the random generator that picks the first mix centres.
  final int randomSeed;
  final int iterations;

  /// Songs shown as examples (and used in the name) per mix.
  final int exampleSongCount;

  /// Files longer than this are never examples.
  final int maxExampleSeconds;

  /// Two songs at least this similar are never both examples.
  final double duplicateSimilarity;

  /// A file name containing one of these words (any case) is never an example.
  final List<String> medleyWords;

  /// A mix whose mean energy is below this is "Calm", otherwise "Energetic".
  final double calmEnergyBelow;

  /// How many mixes Home shows.
  final int homeMixCount;

  /// Home compares each mix with the mean of this many last-played songs.
  final int recentSongsForCloseness;

  /// Night runs from `lateNightStartHour` up to (not including)
  /// `lateNightEndHour`, past midnight when start > end. At night calm mixes
  /// get a bonus and energetic ones a penalty.
  final int lateNightStartHour;
  final int lateNightEndHour;

  bool isLateNight(int hour) => lateNightStartHour <= lateNightEndHour
      ? hour >= lateNightStartHour && hour < lateNightEndHour
      : hour >= lateNightStartHour || hour < lateNightEndHour;
  final double lateNightCalmBonus;
  final double lateNightEnergeticPenalty;

  /// Subtracted from a mix that Home showed yesterday.
  final double shownYesterdayPenalty;
}

/// Label counting rules for the Styles tab.
class LabelTuning {
  const LabelTuning({
    this.styleTopGuesses = 3,
    this.styleMinScore = 0.1,
    this.languageMinConfidence = 0.7,
  });

  factory LabelTuning._read(_Reader r) {
    const d = LabelTuning();
    return LabelTuning(
      styleTopGuesses:
          r.integer('styleTopGuesses', d.styleTopGuesses, min: 1, max: 3),
      styleMinScore: r.number('styleMinScore', d.styleMinScore, min: 0, max: 1),
      languageMinConfidence: r.number(
          'languageMinConfidence', d.languageMinConfidence,
          min: 0, max: 1),
    );
  }

  /// A song counts under a style that is among its first this-many guesses…
  final int styleTopGuesses;

  /// …with at least this score.
  final double styleMinScore;

  /// A language shows only for sung songs with at least this confidence.
  final double languageMinConfidence;
}

/// Reads typed values from one JSON object, noting every fallback.
class _Reader {
  _Reader(this._map, this._prefix, this._problems);

  final Map<String, Object?> _map;
  final String _prefix;
  final List<String> _problems;

  _Reader section(String key) {
    final value = _map[key];
    if (value is Map<String, Object?>) {
      return _Reader(value, '$_prefix$key.', _problems);
    }
    _problems.add('$_prefix$key is missing or not an object');
    return _Reader(const {}, '$_prefix$key.', _problems);
  }

  double number(String key, double fallback, {double? min, double? max}) {
    final value = _map[key];
    if (value is num && _inRange(value, min, max)) return value.toDouble();
    _note(key, value, fallback, min, max);
    return fallback;
  }

  int integer(String key, int fallback, {int? min, int? max}) {
    final value = _map[key];
    if (value is int && _inRange(value, min, max)) return value;
    _note(key, value, fallback, min, max);
    return fallback;
  }

  List<String> words(String key, List<String> fallback) {
    final value = _map[key];
    if (value is List && value.every((w) => w is String && w.isNotEmpty)) {
      return List.unmodifiable(value.cast<String>());
    }
    _note(key, value, fallback, null, null);
    return fallback;
  }

  bool _inRange(num value, num? min, num? max) =>
      (min == null || value >= min) && (max == null || value <= max);

  void _note(String key, Object? value, Object fallback, num? min, num? max) {
    final range = (min != null || max != null)
        ? ' (allowed ${min ?? '-∞'}..${max ?? '∞'})'
        : '';
    _problems.add('$_prefix$key = $value is not valid$range; using $fallback');
  }
}
