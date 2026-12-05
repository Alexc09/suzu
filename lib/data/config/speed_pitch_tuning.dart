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
    this.pitchMarks = const [-6, -3, 0, 3, 6],
  });

  factory SpeedPitchTuning._read(_Reader r) {
    const d = SpeedPitchTuning();
    final minSpeed = r.number('minSpeed', d.minSpeed, min: 0.1, max: 1);
    final maxSpeed = r.number('maxSpeed', d.maxSpeed, min: 1, max: 4);
    final minPitch = r.integer(
      'minPitchSemitones',
      d.minPitchSemitones,
      min: -12,
      max: 0,
    );
    final maxPitch = r.integer(
      'maxPitchSemitones',
      d.maxPitchSemitones,
      min: 0,
      max: 12,
    );
    return SpeedPitchTuning(
      minSpeed: minSpeed,
      maxSpeed: maxSpeed,
      speedStep: r.number('speedStep', d.speedStep, min: 0.01, max: 0.5),
      speedMarks: r._numbersWithin(
        'speedMarks',
        d.speedMarks,
        min: minSpeed,
        max: maxSpeed,
      ),
      minPitchSemitones: minPitch,
      maxPitchSemitones: maxPitch,
      pitchMarks: [
        for (final mark in r._numbersWithin(
          'pitchMarks',
          [for (final mark in d.pitchMarks) mark.toDouble()],
          min: minPitch.toDouble(),
          max: maxPitch.toDouble(),
        ))
          mark.round(),
      ],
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

  /// Pitch moves in whole semitones between these.
  final int minPitchSemitones;
  final int maxPitchSemitones;

  /// Labelled ticks under the pitch slider.
  final List<int> pitchMarks;
}

extension on _Reader {
  /// A list of numbers, each between [min] and [max]; anything else falls back.
  List<double> _numbersWithin(
    String key,
    List<double> fallback, {
    required double min,
    required double max,
  }) {
    final value = _map[key];
    if (value is List &&
        value.isNotEmpty &&
        value.every((n) => n is num && n >= min && n <= max)) {
      return List.unmodifiable([for (final n in value) (n as num).toDouble()]);
    }
    _note(key, value, fallback, min, max);
    return List.unmodifiable(fallback.where((n) => n >= min && n <= max));
  }
}
