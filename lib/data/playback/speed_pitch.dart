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
    this.pitchFollowsSpeed = false,
    this.speedLoan,
    this.pitchLoan,
    this.followLoan,
  });

  static const SpeedPitch normal = SpeedPitch(
    speed: SpeedPitchTuning.normalSpeed,
    // SpeedPitchTuning.normalPitchSemitones, as a double.
    pitchSemitones: 0,
  );

  /// 1.0 is normal speed.
  final double speed;

  /// The pitch set: semitones up (+) or down (−); 0 is the song's own key. Whole when the user sets
  /// it (a value saved before Pitch follows speed may not be). While [pitchFollowsSpeed] it is kept,
  /// and [pitchHeard] plays instead.
  final double pitchSemitones;

  /// "Pitch follows speed" (design 2026-12-10): like a record, slower sounds lower and faster higher.
  final bool pitchFollowsSpeed;

  /// Set while a ready-made sound ("Slowed + reverb") uses the speed: the user's own comes back from
  /// here. Null: [speed] is the user's own. A loan stays while the effects are switched off.
  final SpeedPitchLoan<double>? speedLoan;

  /// As [speedLoan], for the pitch.
  final SpeedPitchLoan<double>? pitchLoan;

  /// As [speedLoan], for [pitchFollowsSpeed] (Slowed + reverb, Nightcore, Vaporwave).
  final SpeedPitchLoan<bool>? followLoan;

  /// The pitch that plays: the record pitch of [speed] while [pitchFollowsSpeed], else the one set.
  /// Exact, not rounded: the player then resamples without pitch correction.
  double get pitchHeard => pitchFollowsSpeed ? recordPitchOf(speed) : pitchSemitones;

  bool get isSpeedNormal => speed == SpeedPitchTuning.normalSpeed;
  bool get isPitchNormal => pitchHeard == SpeedPitchTuning.normalPitchSemitones;

  /// The badge on the mini player and Now playing shows only when this is false.
  bool get isNormal => isSpeedNormal && isPitchNormal;

  SpeedPitch _copy({
    double? speed,
    double? pitchSemitones,
    bool? pitchFollowsSpeed,
    SpeedPitchLoan<double>? Function()? speedLoan,
    SpeedPitchLoan<double>? Function()? pitchLoan,
    SpeedPitchLoan<bool>? Function()? followLoan,
  }) => SpeedPitch(
    speed: speed ?? this.speed,
    pitchSemitones: pitchSemitones ?? this.pitchSemitones,
    pitchFollowsSpeed: pitchFollowsSpeed ?? this.pitchFollowsSpeed,
    speedLoan: speedLoan == null ? this.speedLoan : speedLoan(),
    pitchLoan: pitchLoan == null ? this.pitchLoan : pitchLoan(),
    followLoan: followLoan == null ? this.followLoan : followLoan(),
  );

  /// Set by hand: this value is the user's own from now on, so its loan ends.
  SpeedPitch withOwnSpeed(double speed) =>
      speed == this.speed ? this : _copy(speed: speed, speedLoan: () => null);

  /// A pitch set by hand is heard: a lent Pitch follows speed goes back to the user's own switch
  /// (design: "so the pitch they set is heard"), as the slider cannot move while it is on.
  SpeedPitch withOwnPitch(double pitchSemitones) =>
      pitchSemitones == this.pitchSemitones && followLoan == null
      ? this
      : _copy(
          pitchSemitones: pitchSemitones,
          pitchFollowsSpeed: followLoan?.own,
          pitchLoan: () => null,
          followLoan: () => null,
        );

  /// The switch flipped by hand. The pitch set is kept, and comes back when it is off.
  SpeedPitch withOwnPitchFollowsSpeed(bool isOn) => isOn == pitchFollowsSpeed && followLoan == null
      ? this
      : _copy(pitchFollowsSpeed: isOn, followLoan: () => null);

  /// Only the user's own values; every loan ends.
  SpeedPitch get givenBack => SpeedPitch(
    speed: speedLoan?.own ?? speed,
    pitchSemitones: pitchLoan?.own ?? pitchSemitones,
    pitchFollowsSpeed: followLoan?.own ?? pitchFollowsSpeed,
  );

  /// Lends what isn't null, and gives the others back.
  SpeedPitch lentTo({
    required double? speed,
    required double? pitchSemitones,
    bool? pitchFollowsSpeed,
  }) {
    final own = givenBack;
    return SpeedPitch(
      speed: speed ?? own.speed,
      pitchSemitones: pitchSemitones ?? own.pitchSemitones,
      pitchFollowsSpeed: pitchFollowsSpeed ?? own.pitchFollowsSpeed,
      speedLoan: speed == null ? null : (own: own.speed, lent: speed),
      pitchLoan: pitchSemitones == null ? null : (own: own.pitchSemitones, lent: pitchSemitones),
      followLoan: pitchFollowsSpeed == null
          ? null
          : (own: own.pitchFollowsSpeed, lent: pitchFollowsSpeed),
    );
  }

  /// The loans' values, or while the effects are off the user's own. The loans stay.
  SpeedPitch withLoansPlaying(bool isPlaying) => _copy(
    speed: (isPlaying ? speedLoan?.lent : speedLoan?.own) ?? speed,
    pitchSemitones: (isPlaying ? pitchLoan?.lent : pitchLoan?.own) ?? pitchSemitones,
    pitchFollowsSpeed: (isPlaying ? followLoan?.lent : followLoan?.own) ?? pitchFollowsSpeed,
  );

  /// The nearest value the sliders can show: speed on a step from the slowest speed, both inside
  /// [tuning]'s ranges. The pitch keeps its decimals (one saved before Pitch follows speed).
  SpeedPitch snappedTo(SpeedPitchTuning tuning) {
    final stepCount = ((speed - tuning.minSpeed) / tuning.speedStep).round();
    final steppedSpeed = (tuning.minSpeed + stepCount * tuning.speedStep).clamp(
      tuning.minSpeed,
      tuning.maxSpeed,
    );
    return _copy(
      speed: _withoutFloatNoise(steppedSpeed),
      pitchSemitones: pitchSemitones
          .clamp(tuning.minPitchSemitones, tuning.maxPitchSemitones)
          .toDouble(),
    );
  }

  /// The pitch of a record played at [speed]: 12 × log2(speed) semitones (0.85× is −2.81). Kotlin
  /// turns it back into a frequency ratio equal to the speed, so Sonic resamples without
  /// time-stretching.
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
      other.pitchFollowsSpeed == pitchFollowsSpeed &&
      other.speedLoan == speedLoan &&
      other.pitchLoan == pitchLoan &&
      other.followLoan == followLoan;

  @override
  int get hashCode =>
      Object.hash(speed, pitchSemitones, pitchFollowsSpeed, speedLoan, pitchLoan, followLoan);

  @override
  String toString() =>
      'SpeedPitch($speed×, $pitchSemitones st${pitchFollowsSpeed ? ', follows speed' : ''})';
}
