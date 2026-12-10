import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../config/tuning.dart';

/// The user's [own] value, and the one a ready-made sound plays instead.
typedef SpeedPitchLoan<T> = ({T own, T lent});

/// The playback speed and pitch the user set (spec §4.15). It covers the whole session: this
/// song and the ones after it, until the user resets it.
@immutable
class SpeedPitch {
  const SpeedPitch({
    required this.speed,
    required this.pitchSemitones,
    this.speedLoan,
    this.pitchLoan,
  });

  static const SpeedPitch normal = SpeedPitch(
    speed: SpeedPitchTuning.normalSpeed,
    // SpeedPitchTuning.normalPitchSemitones, as a double.
    pitchSemitones: 0,
  );

  /// 1.0 is normal speed.
  final double speed;

  /// Semitones up (+) or down (−); 0 is the song's own key. Whole when the user sets it; a ready-made
  /// sound played "like a record" lends [recordPitchOf] its speed, which is rarely whole.
  final double pitchSemitones;

  /// Set while a ready-made sound ("Slowed + reverb") uses the speed: the user's own comes back from
  /// here. Null: [speed] is the user's own. A loan stays while the effects are switched off.
  final SpeedPitchLoan<double>? speedLoan;

  /// As [speedLoan], for the pitch.
  final SpeedPitchLoan<double>? pitchLoan;

  bool get isSpeedNormal => speed == SpeedPitchTuning.normalSpeed;
  bool get isPitchNormal => pitchSemitones == SpeedPitchTuning.normalPitchSemitones;

  /// The badge on the mini player and Now playing shows only when this is false.
  bool get isNormal => isSpeedNormal && isPitchNormal;

  /// Set by hand: this value is the user's own from now on, so its loan ends.
  SpeedPitch withOwnSpeed(double speed) => speed == this.speed
      ? this
      : SpeedPitch(speed: speed, pitchSemitones: pitchSemitones, pitchLoan: pitchLoan);

  SpeedPitch withOwnPitch(double pitchSemitones) => pitchSemitones == this.pitchSemitones
      ? this
      : SpeedPitch(speed: speed, pitchSemitones: pitchSemitones, speedLoan: speedLoan);

  /// Only the user's own values; every loan ends.
  SpeedPitch get givenBack =>
      SpeedPitch(speed: speedLoan?.own ?? speed, pitchSemitones: pitchLoan?.own ?? pitchSemitones);

  /// Lends what isn't null, and gives the other one back.
  SpeedPitch lentTo({required double? speed, required double? pitchSemitones}) {
    final own = givenBack;
    return SpeedPitch(
      speed: speed ?? own.speed,
      pitchSemitones: pitchSemitones ?? own.pitchSemitones,
      speedLoan: speed == null ? null : (own: own.speed, lent: speed),
      pitchLoan: pitchSemitones == null ? null : (own: own.pitchSemitones, lent: pitchSemitones),
    );
  }

  /// The loans' values, or while the effects are off the user's own. The loans stay.
  SpeedPitch withLoansPlaying(bool isPlaying) => SpeedPitch(
    speed: (isPlaying ? speedLoan?.lent : speedLoan?.own) ?? speed,
    pitchSemitones: (isPlaying ? pitchLoan?.lent : pitchLoan?.own) ?? pitchSemitones,
    speedLoan: speedLoan,
    pitchLoan: pitchLoan,
  );

  /// The nearest value the sliders can show: speed on a step from the slowest speed, both inside
  /// [tuning]'s ranges. The pitch keeps its decimals ([recordPitchOf]).
  SpeedPitch snappedTo(SpeedPitchTuning tuning) {
    final stepCount = ((speed - tuning.minSpeed) / tuning.speedStep).round();
    final steppedSpeed = (tuning.minSpeed + stepCount * tuning.speedStep).clamp(
      tuning.minSpeed,
      tuning.maxSpeed,
    );
    return SpeedPitch(
      speed: _withoutFloatNoise(steppedSpeed),
      pitchSemitones: pitchSemitones
          .clamp(tuning.minPitchSemitones, tuning.maxPitchSemitones)
          .toDouble(),
      speedLoan: speedLoan,
      pitchLoan: pitchLoan,
    );
  }

  /// The pitch of a record played at [speed]: 12 × log2(speed) semitones (0.85× is −2.81). Media3
  /// turns it back into a frequency ratio equal to the speed, so it resamples without time-stretching.
  static double recordPitchOf(double speed) => 12 * math.log(speed) / math.ln2;

  /// 0.5 + 15 × 0.05 is 1.2500000000000002 in floating point; 4 decimals is finer than any
  /// allowed step (tuning.json allows 0.01 and up), so rounding keeps 1.25 equal to 1.25.
  static double _withoutFloatNoise(double value) => (value * _decimalScale).round() / _decimalScale;
  static const double _decimalScale = 10000;

  @override
  bool operator ==(Object other) =>
      other is SpeedPitch &&
      other.speed == speed &&
      other.pitchSemitones == pitchSemitones &&
      other.speedLoan == speedLoan &&
      other.pitchLoan == pitchLoan;

  @override
  int get hashCode => Object.hash(speed, pitchSemitones, speedLoan, pitchLoan);

  @override
  String toString() => 'SpeedPitch($speed×, $pitchSemitones st)';
}
