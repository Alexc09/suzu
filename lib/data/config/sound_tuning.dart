part of 'tuning.dart';

/// One equalizer preset's peaking points, as `[Hz, dB, Q]`.
@immutable
class SoundPresetTuning {
  const SoundPresetTuning(this.id, this.points);

  /// One of [SoundTuning.presetIds]; Kotlin saves it and the wording is in the ARB file.
  final String id;
  final List<({double frequencyHz, double gainDb, double q})> points;
}

/// The Sound page (spec §4.18, §6.16): presets, slider ranges, points, loudness targets and the
/// AutoEq sheet. The filter maths itself (shelf frequencies, the 181-point grid) must match the
/// Kotlin sound engine, so it stays in code (`lib/data/sound/eq_math.dart`).
class SoundTuning {
  const SoundTuning({
    this.presets = _defaultPresets,
    this.gainLimitDb = 12,
    this.gainStepDb = 0.5,
    this.snapToZeroWithinDb = 0.5,
    this.preampMinDb = -15,
    this.preampMaxDb = 6,
    this.maxPoints = 10,
    this.minQ = 0.3,
    this.maxQ = 10,
    this.newPointQ = 1.4,
    this.loudnessTargetsLufs = const [-18, -14, -11],
    this.autoEqResultLimit = 50,
    this.autoEqPopularIds = _defaultPopularIds,
  });

  factory SoundTuning._read(_Reader r) {
    const d = SoundTuning();
    final minQ = r.number('minQ', d.minQ, min: 0.1, max: 1);
    final maxQ = r.number('maxQ', d.maxQ, min: 2, max: 30);
    return SoundTuning(
      presets: r._presets('presets', d.presets),
      gainLimitDb: r.number('gainLimitDb', d.gainLimitDb, min: 1, max: 24),
      gainStepDb: r.number('gainStepDb', d.gainStepDb, min: 0.1, max: 2),
      snapToZeroWithinDb: r.number('snapToZeroWithinDb', d.snapToZeroWithinDb, min: 0, max: 2),
      preampMinDb: r.number('preampMinDb', d.preampMinDb, min: -30, max: 0),
      preampMaxDb: r.number('preampMaxDb', d.preampMaxDb, min: 0, max: 12),
      maxPoints: r.integer('maxPoints', d.maxPoints, min: 1, max: 20),
      minQ: minQ,
      maxQ: maxQ,
      newPointQ: r.number('newPointQ', d.newPointQ, min: minQ, max: maxQ),
      loudnessTargetsLufs: r._loudnessTargets('loudnessTargetsLufs', d.loudnessTargetsLufs),
      autoEqResultLimit: r.integer('autoEqResultLimit', d.autoEqResultLimit, min: 5, max: 500),
      autoEqPopularIds: r.words('autoEqPopularIds', d.autoEqPopularIds),
    );
  }

  /// The preset ids the app has names for, in the order the chips show.
  static const List<String> presetIds = ['flat', 'bass', 'vocal', 'treble', 'classical', 'night'];

  /// Set by hand: the chip "Custom" shows.
  static bool isCustom(String preset) => !presetIds.contains(preset);

  static const _defaultPopularIds = [
    'oratory1990-sennheiser-hd-600',
    'oratory1990-sennheiser-hd-650',
    'oratory1990-sony-wh-1000xm4',
    'crinacle-711-apple-airpods-pro-2-anc-mode',
    'oratory1990-beyerdynamic-dt-770-pro',
    'oratory1990-audio-technica-ath-m50x',
    'oratory1990-samsung-galaxy-buds2-pro',
    'oratory1990-moondrop-aria',
  ];

  static const _defaultPresets = [
    SoundPresetTuning('flat', []),
    SoundPresetTuning('bass', [
      (frequencyHz: 60, gainDb: 5, q: 0.8),
      (frequencyHz: 160, gainDb: 2, q: 1.0),
    ]),
    SoundPresetTuning('vocal', [
      (frequencyHz: 200, gainDb: -2, q: 0.9),
      (frequencyHz: 1800, gainDb: 2.5, q: 1.0),
      (frequencyHz: 4000, gainDb: 3, q: 1.2),
    ]),
    SoundPresetTuning('treble', [
      (frequencyHz: 5000, gainDb: 2.5, q: 0.9),
      (frequencyHz: 12000, gainDb: 4.5, q: 0.7),
    ]),
    SoundPresetTuning('classical', [
      (frequencyHz: 70, gainDb: 2.5, q: 0.8),
      (frequencyHz: 800, gainDb: -1.5, q: 0.7),
      (frequencyHz: 9000, gainDb: 3, q: 0.8),
    ]),
    SoundPresetTuning('night', [
      (frequencyHz: 50, gainDb: -4, q: 0.8),
      (frequencyHz: 2500, gainDb: 2.5, q: 0.9),
      (frequencyHz: 9000, gainDb: -3, q: 0.8),
    ]),
  ];

  /// One entry per id in [presetIds], in that order.
  final List<SoundPresetTuning> presets;

  /// Bass, Treble and point gains go from −this to +this dB…
  final double gainLimitDb;

  /// …in steps of this size…
  final double gainStepDb;

  /// …and a slider value this close to 0 snaps to 0.
  final double snapToZeroWithinDb;

  final double preampMinDb;
  final double preampMaxDb;

  /// Most peaking points in Advanced.
  final int maxPoints;

  /// A point's width (Q) range, on a log slider.
  final double minQ;
  final double maxQ;

  /// A point added by a tap starts with this Q.
  final double newPointQ;

  /// Quiet, Normal and Loud, in LUFS.
  final List<double> loudnessTargetsLufs;

  /// The AutoEq sheet shows at most this many results.
  final int autoEqResultLimit;

  /// AutoEq model ids "Popular models" shows when the search is empty, in order.
  final List<String> autoEqPopularIds;

  SoundPresetTuning? presetById(String id) => presets.where((p) => p.id == id).firstOrNull;
}

extension on _Reader {
  /// Every known preset once, each point inside the design's ranges; anything else falls back.
  List<SoundPresetTuning> _presets(String key, List<SoundPresetTuning> fallback) {
    final value = _map[key];
    final parsed = <SoundPresetTuning>[];
    if (value is List) {
      for (final entry in value) {
        if (entry is! Map<String, Object?>) break;
        final id = entry['id'];
        final points = entry['points'];
        if (id is! String || !SoundTuning.presetIds.contains(id) || points is! List) break;
        final read = [
          for (final point in points)
            if (point is List &&
                point.length == 3 &&
                point.every((n) => n is num) &&
                (point[0] as num) >= 20 &&
                (point[0] as num) <= 20000 &&
                (point[1] as num).abs() <= 24 &&
                (point[2] as num) > 0)
              (
                frequencyHz: (point[0] as num).toDouble(),
                gainDb: (point[1] as num).toDouble(),
                q: (point[2] as num).toDouble(),
              ),
        ];
        if (read.length != points.length) break;
        parsed.add(SoundPresetTuning(id, List.unmodifiable(read)));
      }
      final ids = [for (final preset in parsed) preset.id];
      if (listEquals(ids, SoundTuning.presetIds)) return List.unmodifiable(parsed);
    }
    _note(key, value, 'the design presets', null, null);
    return fallback;
  }

  /// Three targets (Quiet, Normal, Loud), rising, each −30 to 0 LUFS.
  List<double> _loudnessTargets(String key, List<double> fallback) {
    final value = _map[key];
    if (value is List && value.length == fallback.length && value.every((n) => n is num)) {
      final targets = [for (final n in value) (n as num).toDouble()];
      final isRising = [
        for (var i = 1; i < targets.length; i++) targets[i] > targets[i - 1],
      ].every((rising) => rising);
      if (isRising && targets.every((t) => t >= -30 && t <= 0)) return List.unmodifiable(targets);
    }
    _note(key, value, fallback, -30, 0);
    return fallback;
  }
}
