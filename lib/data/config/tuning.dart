import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../platform/models.dart';
import '../sound/sound_effect.dart';

// One part file per section of the JSON.
part 'analysis_tuning.dart';
part 'backup_tuning.dart';
part 'battery_helper_tuning.dart';
part 'car_tuning.dart';
part 'chord_progression_tuning.dart';
part 'effects_tuning.dart';
part 'home_tuning.dart';
part 'label_tuning.dart';
part 'library_chords_tuning.dart';
part 'library_tuning.dart';
part 'long_mix_tuning.dart';
part 'mix_tuning.dart';
part 'more_like_this_tuning.dart';
part 'music_map_tuning.dart';
part 'play_tuning.dart';
part 'playback_tuning.dart';
part 'playlist_import_tuning.dart';
part 'queue_tuning.dart';
part 'search_tuning.dart';
part 'smart_length_tuning.dart';
part 'song_tag_tuning.dart';
part 'sound_tuning.dart';
part 'speed_pitch_tuning.dart';
part 'stats_tuning.dart';
part 'tag_fix_tuning.dart';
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
