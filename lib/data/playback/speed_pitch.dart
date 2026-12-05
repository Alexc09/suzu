import 'package:flutter/foundation.dart';

import '../config/tuning.dart';

/// The playback speed and pitch the user set (spec §4.15). It covers the whole session: this
/// song and the ones after it, until the user resets it.
@immutable
class SpeedPitch {
  const SpeedPitch({required this.speed, required this.pitchSemitones});

  static const SpeedPitch normal = SpeedPitch(
    speed: SpeedPitchTuning.normalSpeed,
    pitchSemitones: SpeedPitchTuning.normalPitchSemitones,
  );

  /// 1.0 is normal speed.
  final double speed;

  /// Whole semitones up (+) or down (−); 0 is the song's own key.
  final int pitchSemitones;

  bool get isSpeedNormal => speed == SpeedPitchTuning.normalSpeed;
  bool get isPitchNormal =>
      pitchSemitones == SpeedPitchTuning.normalPitchSemitones;

  /// The badge on the mini player and Now playing shows only when this is false.
  bool get isNormal => isSpeedNormal && isPitchNormal;

  SpeedPitch copyWith({double? speed, int? pitchSemitones}) => SpeedPitch(
    speed: speed ?? this.speed,
    pitchSemitones: pitchSemitones ?? this.pitchSemitones,
  );

  /// The nearest value the sliders can show: speed on a step from the slowest speed, pitch in
  /// whole semitones, both inside [tuning]'s ranges.
  SpeedPitch snappedTo(SpeedPitchTuning tuning) {
    final stepCount = ((speed - tuning.minSpeed) / tuning.speedStep).round();
    final steppedSpeed = (tuning.minSpeed + stepCount * tuning.speedStep).clamp(
      tuning.minSpeed,
      tuning.maxSpeed,
    );
    return SpeedPitch(
      speed: _withoutFloatNoise(steppedSpeed),
      pitchSemitones: pitchSemitones.clamp(
        tuning.minPitchSemitones,
        tuning.maxPitchSemitones,
      ),
    );
  }

  /// 0.5 + 15 × 0.05 is 1.2500000000000002 in floating point; 4 decimals is finer than any
  /// allowed step (tuning.json allows 0.01 and up), so rounding keeps 1.25 equal to 1.25.
  static double _withoutFloatNoise(double value) =>
      (value * _decimalScale).round() / _decimalScale;
  static const double _decimalScale = 10000;

  @override
  bool operator ==(Object other) =>
      other is SpeedPitch &&
      other.speed == speed &&
      other.pitchSemitones == pitchSemitones;

  @override
  int get hashCode => Object.hash(speed, pitchSemitones);

  @override
  String toString() => 'SpeedPitch($speed×, $pitchSemitones st)';
}
