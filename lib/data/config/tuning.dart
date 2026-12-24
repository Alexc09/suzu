import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../platform/models.dart';
import '../sound/sound_effect.dart';

// Milestone 2 sections, each in its own part file.
part 'battery_helper_tuning.dart';
part 'sound_tuning.dart';
part 'speed_pitch_tuning.dart';

// Milestone 5 sections.
part 'search_tuning.dart';

// Milestone 4 sections.
part 'playlist_import_tuning.dart';
part 'backup_tuning.dart';
// Milestone 6 sections.
part 'car_tuning.dart';

// Later sections.
part 'chord_progression_tuning.dart';
part 'library_chords_tuning.dart';
part 'effects_tuning.dart';
part 'library_tuning.dart';
part 'long_mix_tuning.dart';
part 'music_map_tuning.dart';
part 'playback_tuning.dart';
part 'tag_fix_tuning.dart';
part 'smart_length_tuning.dart';
part 'trim_song_tuning.dart';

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
    this.home = const HomeTuning(),
    this.songTags = const SongTagTuning(),
    this.queue = const QueueTuning(),
    this.analysis = const AnalysisTuning(),
    this.speedPitch = const SpeedPitchTuning(),
    this.batteryHelper = const BatteryHelperTuning(),
    this.plays = const PlayTuning(),
    this.stats = const StatsTuning(),
    this.search = const SearchTuning(),
    this.sound = const SoundTuning(),
    this.effects = const EffectsTuning(),
    this.playlistImport = const PlaylistImportTuning(),
    this.backup = const BackupTuning(),
    this.car = const CarTuning(),
    this.library = const LibraryTuning(),
    this.playback = const PlaybackTuning(),
    this.tagFixes = const TagFixTuning(),
    this.trimSong = const TrimSongTuning(),
    this.longMixes = const LongMixTuning(),
    this.chordProgressions = const ChordProgressionTuning(),
    this.libraryChords = const LibraryChordsTuning(),
    this.smartLength = const SmartLengthTuning(),
    this.musicMap = const MusicMapTuning(),
  });

  /// The asset path of the editable file.
  static const String assetPath = 'assets/config/tuning.json';

  /// The format version this code reads.
  static const int formatVersion = 1;

  final MoreLikeThisTuning moreLikeThis;
  final MixTuning mixes;
  final LabelTuning labels;
  final HomeTuning home;
  final SongTagTuning songTags;
  final QueueTuning queue;
  final AnalysisTuning analysis;
  final SpeedPitchTuning speedPitch;
  final BatteryHelperTuning batteryHelper;
  final PlayTuning plays;
  final StatsTuning stats;
  final SearchTuning search;
  final SoundTuning sound;
  final EffectsTuning effects;
  final PlaylistImportTuning playlistImport;
  final BackupTuning backup;
  final CarTuning car;
  final LibraryTuning library;
  final PlaybackTuning playback;
  final TagFixTuning tagFixes;
  final TrimSongTuning trimSong;
  final LongMixTuning longMixes;
  final ChordProgressionTuning chordProgressions;
  final LibraryChordsTuning libraryChords;
  final SmartLengthTuning smartLength;
  final MusicMapTuning musicMap;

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
      home: HomeTuning._read(reader.section('home')),
      songTags: SongTagTuning._read(reader.section('songTags')),
      queue: QueueTuning._read(reader.section('queue')),
      analysis: AnalysisTuning._read(reader.section('analysis')),
      speedPitch: SpeedPitchTuning._read(reader.section('speedPitch')),
      batteryHelper: BatteryHelperTuning._read(reader.section('batteryHelper')),
      plays: PlayTuning._read(reader.section('plays')),
      stats: StatsTuning._read(reader.section('stats')),
      search: SearchTuning._read(reader.section('search')),
      sound: SoundTuning._read(reader.section('sound')),
      effects: EffectsTuning._read(reader.section('effects')),
      playlistImport: PlaylistImportTuning._read(reader.section('playlistImport')),
      backup: BackupTuning._read(reader.section('backup')),
      car: CarTuning._read(reader.section('car')),
      library: LibraryTuning._read(reader.section('library')),
      playback: PlaybackTuning._read(reader.section('playback')),
      tagFixes: TagFixTuning._read(reader.section('tagFixes')),
      trimSong: TrimSongTuning._read(reader.section('trimSong')),
      longMixes: LongMixTuning._read(reader.section('longMixes')),
      chordProgressions: ChordProgressionTuning._read(reader.section('chordProgressions')),
      libraryChords: LibraryChordsTuning._read(reader.section('libraryChords')),
      smartLength: SmartLengthTuning._read(reader.section('smartLength')),
      musicMap: MusicMapTuning._read(reader.section('musicMap')),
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
    this.recentlyPlayedSongCount = 5,
    this.sheetSongCount = 5,
    this.emptyQueueSongCount = 20,
    this.mapSongCount = 40,
  });

  factory MoreLikeThisTuning._read(_Reader r) {
    const d = MoreLikeThisTuning();
    return MoreLikeThisTuning(
      seedWeight: r.number('seedWeight', d.seedWeight, min: 0, max: 1),
      lastSongWeight: r.number('lastSongWeight', d.lastSongWeight, min: 0, max: 1),
      randomness: r.number('randomness', d.randomness, min: 0, max: 1),
      recentlyPlayedSongCount: r.integer(
        'recentlyPlayedSongCount',
        d.recentlyPlayedSongCount,
        min: 0,
        max: 10000,
      ),
      sheetSongCount: r.integer('sheetSongCount', d.sheetSongCount, min: 1, max: 100),
      emptyQueueSongCount: r.integer(
        'emptyQueueSongCount',
        d.emptyQueueSongCount,
        min: 1,
        max: 1000,
      ),
      mapSongCount: r.integer('mapSongCount', d.mapSongCount, min: 1, max: 1000),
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

  /// How many songs Now playing's More like this sheet shows and queues (spec §4.14).
  final int sheetSongCount;

  /// How many songs the empty queue's "Play more like this" adds (spec §4.17 "Empty").
  final int emptyQueueSongCount;

  /// How many songs a tap on a song of the music map plays: that song, then songs like it.
  final int mapSongCount;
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
    this.minSongs = 3,
    this.recentSongsForCloseness = 5,
    this.lateNightStartHour = 22,
    this.lateNightEndHour = 6,
    this.lateNightCalmBonus = 0.1,
    this.lateNightEnergeticPenalty = 0.1,
    this.shownYesterdayPenalty = 0.15,
    this.guessMinSongs = 5,
  });

  factory MixTuning._read(_Reader r) {
    const d = MixTuning();
    return MixTuning(
      mixCount: r.integer('mixCount', d.mixCount, min: 1, max: 100),
      randomSeed: r.integer('randomSeed', d.randomSeed, min: 0),
      iterations: r.integer('iterations', d.iterations, min: 1, max: 1000),
      exampleSongCount: r.integer('exampleSongCount', d.exampleSongCount, min: 1, max: 10),
      maxExampleSeconds: r.integer('maxExampleSeconds', d.maxExampleSeconds, min: 1),
      duplicateSimilarity: r.number('duplicateSimilarity', d.duplicateSimilarity, min: 0, max: 1),
      medleyWords: r.words('medleyWords', d.medleyWords),
      calmEnergyBelow: r.number('calmEnergyBelow', d.calmEnergyBelow, min: -1, max: 1),
      homeMixCount: r.integer('homeMixCount', d.homeMixCount, min: 0, max: 20),
      minSongs: r.integer('minSongs', d.minSongs, min: 1, max: 10000),
      recentSongsForCloseness: r.integer(
        'recentSongsForCloseness',
        d.recentSongsForCloseness,
        min: 1,
        max: 100,
      ),
      lateNightStartHour: r.integer('lateNightStartHour', d.lateNightStartHour, min: 0, max: 23),
      lateNightEndHour: r.integer('lateNightEndHour', d.lateNightEndHour, min: 0, max: 23),
      lateNightCalmBonus: r.number('lateNightCalmBonus', d.lateNightCalmBonus, min: 0, max: 1),
      lateNightEnergeticPenalty: r.number(
        'lateNightEnergeticPenalty',
        d.lateNightEnergeticPenalty,
        min: 0,
        max: 1,
      ),
      shownYesterdayPenalty: r.number(
        'shownYesterdayPenalty',
        d.shownYesterdayPenalty,
        min: 0,
        max: 1,
      ),
      guessMinSongs: r.integer('guessMinSongs', d.guessMinSongs, min: 1, max: 10000),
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

  /// A mix with fewer songs than this is shown nowhere (Home, All sound mixes, Search, the car).
  final int minSongs;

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

  /// A style or language shows on a mix only if at least this many of its
  /// songs have it ("Sounds like" chips and the guess line).
  final int guessMinSongs;
}

/// Label counting rules for the Styles tab.
class LabelTuning {
  const LabelTuning({
    this.styleTopGuesses = 3,
    this.styleMinScore = 0.1,
    this.languageMinConfidence = 0.7,
    this.moodMinScore = 0.7,
    this.instrumentTopRank = 3,
    this.instrumentMinScore = 0.3,
  });

  factory LabelTuning._read(_Reader r) {
    const d = LabelTuning();
    return LabelTuning(
      styleTopGuesses: r.integer('styleTopGuesses', d.styleTopGuesses, min: 1, max: 3),
      styleMinScore: r.number('styleMinScore', d.styleMinScore, min: 0, max: 1),
      languageMinConfidence: r.number(
        'languageMinConfidence',
        d.languageMinConfidence,
        min: 0,
        max: 1,
      ),
      moodMinScore: r.number('moodMinScore', d.moodMinScore, min: 0, max: 1),
      instrumentTopRank: r.integer('instrumentTopRank', d.instrumentTopRank, min: 1, max: 40),
      instrumentMinScore: r.number('instrumentMinScore', d.instrumentMinScore, min: 0, max: 1),
    );
  }

  /// A song counts under a style that is among its first this-many guesses…
  final int styleTopGuesses;

  /// …with at least this score.
  final double styleMinScore;

  /// A language shows only for sung songs with at least this confidence.
  final double languageMinConfidence;

  /// A mood shows from this score (the strongest of the first four always shows).
  final double moodMinScore;

  /// An Instrument tag shows when its label is among the song's this-many
  /// highest of the 40 instrument scores…
  final int instrumentTopRank;

  /// …and scores at least this.
  final double instrumentMinScore;
}

/// How many songs Home's rows show, and the mix strip rule (spec §4.1, §6.13).
class HomeTuning {
  const HomeTuning({
    this.recentlyPlayedCount = 10,
    this.favouritesCount = 20,
    this.mostPlayedCount = 10,
    this.moreLikeCount = 8,
    this.mixStripSongCount = 8,
    this.row1SearchDepth = 30,
    this.mixStripMaxSongSeconds = 600,
  });

  factory HomeTuning._read(_Reader r) {
    const d = HomeTuning();
    return HomeTuning(
      recentlyPlayedCount: r.integer(
        'recentlyPlayedCount',
        d.recentlyPlayedCount,
        min: 1,
        max: 100,
      ),
      favouritesCount: r.integer('favouritesCount', d.favouritesCount, min: 1, max: 100),
      mostPlayedCount: r.integer('mostPlayedCount', d.mostPlayedCount, min: 1, max: 100),
      moreLikeCount: r.integer('moreLikeCount', d.moreLikeCount, min: 1, max: 100),
      mixStripSongCount: r.integer('mixStripSongCount', d.mixStripSongCount, min: 1, max: 100),
      row1SearchDepth: r.integer('row1SearchDepth', d.row1SearchDepth, min: 1, max: 1000),
      mixStripMaxSongSeconds: r.integer('mixStripMaxSongSeconds', d.mixStripMaxSongSeconds, min: 1),
    );
  }

  /// Songs in the "Recently played" carousel.
  final int recentlyPlayedCount;

  /// Songs in the Favourites strip.
  final int favouritesCount;

  /// Songs in "Most played this month".
  final int mostPlayedCount;

  /// Songs in Row 1, "More like what you played".
  final int moreLikeCount;

  /// Songs in each sound mix strip (the examples count towards it).
  final int mixStripSongCount;

  /// Recently played songs searched for Row 1's song: the newest one with
  /// sound tags. The mix pages use the same number, so "On Home now" matches.
  final int row1SearchDepth;

  /// Files longer than this (medleys) are left out of mix strips.
  final int mixStripMaxSongSeconds;
}

/// The words for a song's AI tags (spec §0 "Energy", §4.14, §6.2–6.5).
class SongTagTuning {
  const SongTagTuning({
    this.styleSureFrom = 0.40,
    this.styleMaybeFrom = 0.20,
    this.tempoMediumFromBpm = 90,
    this.tempoFastFromBpm = 130,
    this.energyCalmBelow = 0.0,
    this.energyEnergeticAbove = 0.25,
    this.matchVeryCloseFrom = 0.85,
    this.matchCloseFrom = 0.70,
  });

  factory SongTagTuning._read(_Reader r) {
    const d = SongTagTuning();
    return SongTagTuning(
      styleSureFrom: r.number('styleSureFrom', d.styleSureFrom, min: 0, max: 1),
      styleMaybeFrom: r.number('styleMaybeFrom', d.styleMaybeFrom, min: 0, max: 1),
      tempoMediumFromBpm: r.number('tempoMediumFromBpm', d.tempoMediumFromBpm, min: 1, max: 400),
      tempoFastFromBpm: r.number('tempoFastFromBpm', d.tempoFastFromBpm, min: 1, max: 400),
      energyCalmBelow: r.number('energyCalmBelow', d.energyCalmBelow, min: -1, max: 1),
      energyEnergeticAbove: r.number(
        'energyEnergeticAbove',
        d.energyEnergeticAbove,
        min: -1,
        max: 1,
      ),
      matchVeryCloseFrom: r.number('matchVeryCloseFrom', d.matchVeryCloseFrom, min: 0, max: 1),
      matchCloseFrom: r.number('matchCloseFrom', d.matchCloseFrom, min: 0, max: 1),
    );
  }

  /// Top style score from which the style is "Sounds like: …" (sure)…
  final double styleSureFrom;

  /// …and from which it is "Maybe …"; below it, "Style: unsure".
  final double styleMaybeFrom;

  /// Tempo is "slow" below this BPM…
  final double tempoMediumFromBpm;

  /// …"medium" below this one, and "fast" from it.
  final double tempoFastFromBpm;

  /// Energy = (danceability + happy + aggressive)/3 − relaxed/3. "Calm" below
  /// this…
  final double energyCalmBelow;

  /// …"Energetic" above this, "Steady" in between.
  final double energyEnergeticAbove;

  /// More like this: "Very close match" from this similarity…
  final double matchVeryCloseFrom;

  /// …"Close match" from this one, "Loosely similar" below it.
  final double matchCloseFrom;
}

/// The Queue page (spec §4.17) and shuffle.
class QueueTuning {
  const QueueTuning({
    this.pageSize = 30,
    this.similarityShuffleTopCount = 3,
    this.similarityShuffleFitInPercent = 30,
  });

  factory QueueTuning._read(_Reader r) {
    const d = QueueTuning();
    return QueueTuning(
      pageSize: r.integer('pageSize', d.pageSize, min: 1, max: 1000),
      similarityShuffleTopCount: r.integer(
        'similarityShuffleTopCount',
        d.similarityShuffleTopCount,
        min: 1,
        max: 100,
      ),
      similarityShuffleFitInPercent: r.integer(
        'similarityShuffleFitInPercent',
        d.similarityShuffleFitInPercent,
        min: 0,
        max: 100,
      ),
    );
  }

  /// Up next shows this many songs, then "Show 30 more" adds as many again.
  final int pageSize;

  /// "Shuffle by similarity" picks each next song at random among this many songs most similar
  /// to the one before (1 = always the most similar).
  final int similarityShuffleTopCount;

  /// "Shuffle by similarity" keeps this share of the songs for last and puts each of them between
  /// the two songs where it fits best (0 = none).
  final int similarityShuffleFitInPercent;
}

/// On-phone song analysis.
class AnalysisTuning {
  const AnalysisTuning({this.saveBatchSongCount = 20});

  factory AnalysisTuning._read(_Reader r) => AnalysisTuning(
    saveBatchSongCount: r.integer(
      'saveBatchSongCount',
      const AnalysisTuning().saveBatchSongCount,
      min: 1,
      max: 1000,
    ),
  );

  /// Analysed songs are saved (and screens redraw) this many at a time.
  final int saveBatchSongCount;
}

/// What counts as "a play" for Recently played, Most played, Stats and the AI rows: the song
/// played for at least [countMinSeconds], or for at least [countMinPercent] of its length
/// (so a 40-second song counts after 20 s). Pauses and seeks are left out.
class PlayTuning {
  const PlayTuning({this.countMinSeconds = 30, this.countMinPercent = 50});

  factory PlayTuning._read(_Reader r) {
    const d = PlayTuning();
    return PlayTuning(
      countMinSeconds: r.integer('countMinSeconds', d.countMinSeconds, min: 1, max: 3600),
      countMinPercent: r.integer('countMinPercent', d.countMinPercent, min: 1, max: 100),
    );
  }

  final int countMinSeconds;
  final int countMinPercent;

  int get countMinMs => countMinSeconds * Duration.millisecondsPerSecond;

  /// The rule for one play of a song [durationMs] long; 0 when its length is not known, and then
  /// only [countMinSeconds] counts.
  bool counts({required int playedMs, required int durationMs}) =>
      playedMs >= countMinMs || (durationMs > 0 && playedMs * 100 >= durationMs * countMinPercent);
}

/// Stats › Listening.
class StatsTuning {
  const StatsTuning({
    this.listeningWeekCount = 4,
    this.mostPlayedSongCount = 5,
    this.topArtistCount = 4,
  });

  factory StatsTuning._read(_Reader r) {
    const d = StatsTuning();
    return StatsTuning(
      listeningWeekCount: r.integer('listeningWeekCount', d.listeningWeekCount, min: 1, max: 52),
      mostPlayedSongCount: r.integer(
        'mostPlayedSongCount',
        d.mostPlayedSongCount,
        min: 1,
        max: 100,
      ),
      topArtistCount: r.integer('topArtistCount', d.topArtistCount, min: 1, max: 100),
    );
  }

  /// Weeks (7-day spans back from now) in "Listening time"; the songs and artists cover the
  /// same span.
  final int listeningWeekCount;
  final int mostPlayedSongCount;
  final int topArtistCount;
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
    final range = (min != null || max != null) ? ' (allowed ${min ?? '-∞'}..${max ?? '∞'})' : '';
    _problems.add('$_prefix$key = $value is not valid$range; using $fallback');
  }
}
