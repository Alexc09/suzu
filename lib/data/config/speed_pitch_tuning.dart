part of 'tuning.dart';

/// The Speed and pitch sheet (spec §4.15, §6.17): ranges, steps and tick marks.
class SpeedPitchTuning {
  const SpeedPitchTuning({
    this.minSpeed = 0.5,
    this.maxSpeed = 2.0,
    this.speedStep = 0.05,
    this.speedMarks = const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0],
    this.minPitchSemitones = -6,
    this.maxPitchSemitones = 6,
    this.pitchStep = 0.1,
    this.pitchMarks = const [-6, -3, 0, 3, 6],
    this.tileStartSpeed = 0.85,
    this.tileStartPitch = 2,
    this.bigSpeedStep = 0.25,
    this.bigPitchStep = 3,
  });

  factory SpeedPitchTuning._read(_Reader r) {
    const d = SpeedPitchTuning();
    final minSpeed = r.number('minSpeed', d.minSpeed, min: 0.1, max: 1);
    final maxSpeed = r.number('maxSpeed', d.maxSpeed, min: 1, max: 4);
    final minPitch = r.integer('minPitchSemitones', d.minPitchSemitones, min: -12, max: 0);
    final maxPitch = r.integer('maxPitchSemitones', d.maxPitchSemitones, min: 0, max: 12);
    return SpeedPitchTuning(
      minSpeed: minSpeed,
      maxSpeed: maxSpeed,
      speedStep: r.number('speedStep', d.speedStep, min: 0.01, max: 0.5),
      speedMarks: r._numbersWithin('speedMarks', d.speedMarks, min: minSpeed, max: maxSpeed),
      minPitchSemitones: minPitch,
      maxPitchSemitones: maxPitch,
      pitchStep: r.number('pitchStep', d.pitchStep, min: 0.01, max: 1),
      pitchMarks: [
        for (final mark in r._numbersWithin(
          'pitchMarks',
          [for (final mark in d.pitchMarks) mark.toDouble()],
          min: minPitch.toDouble(),
          max: maxPitch.toDouble(),
        ))
          mark.round(),
      ],
      tileStartSpeed: r._tileStart(
        'tileStartSpeed',
        d.tileStartSpeed,
        normal: normalSpeed,
        min: minSpeed,
        max: maxSpeed,
      ),
      tileStartPitch: r
          ._tileStart(
            'tileStartPitch',
            d.tileStartPitch.toDouble(),
            normal: normalPitchSemitones.toDouble(),
            min: minPitch.toDouble(),
            max: maxPitch.toDouble(),
          )
          .round(),
      bigSpeedStep: r.number('bigSpeedStep', d.bigSpeedStep, min: 0.05, max: 1),
      bigPitchStep: r.integer('bigPitchStep', d.bigPitchStep, min: 1, max: 12),
    );
  }

  /// Normal speed and pitch: what Reset goes back to, and when no badge shows.
  static const double normalSpeed = 1.0;
  static const int normalPitchSemitones = 0;

  final double minSpeed;
  final double maxSpeed;

  /// The speed slider moves in steps of this size.
  final double speedStep;

  /// Labelled ticks under the speed slider.
  final List<double> speedMarks;

  /// Pitch moves between these.
  final int minPitchSemitones;
  final int maxPitchSemitones;

  /// The pitch slider moves in steps of this size, in semitones.
  final double pitchStep;

  /// Labelled ticks under the pitch slider.
  final List<int> pitchMarks;

  /// What the first tap on the tiles Speed and Pitch in "EQ & FX" sets.
  final double tileStartSpeed;
  final int tileStartPitch;

  /// Page Up and Page Down on those tiles.
  final double bigSpeedStep;
  final int bigPitchStep;
}

extension on _Reader {
  /// The first value of a tile. [normal] would switch nothing on: it falls back.
  double _tileStart(
    String key,
    double fallback, {
    required double normal,
    required double min,
    required double max,
  }) {
    final start = number(key, fallback, min: min, max: max);
    if (start != normal) return start;
    _note(key, start, fallback, min, max);
    return fallback;
  }

  /// A list of numbers, each between [min] and [max]; anything else falls back.
  List<double> _numbersWithin(
    String key,
    List<double> fallback, {
    required double min,
    required double max,
  }) {
    final value = _map[key];
    if (value is List && value.isNotEmpty && value.every((n) => n is num && n >= min && n <= max)) {
      return List.unmodifiable([for (final n in value) (n as num).toDouble()]);
    }
    _note(key, value, fallback, min, max);
    return List.unmodifiable(fallback.where((n) => n >= min && n <= max));
  }
}
