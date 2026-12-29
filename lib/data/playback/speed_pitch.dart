import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../config/tuning.dart';

part 'sound_speed_pitch.dart';

/// The user's [own] value, and the one a sound of "EQ & FX" plays instead.
typedef SpeedPitchLoan<T> = ({T own, T lent});

/// The playback speed and pitch that are heard (spec §4.15), for this song and the ones after it: the
/// user's own, or those of the sound set in "EQ & FX" ([ofSound]), which are loans. There is only
/// ever one of each, and every screen shows it.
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

  /// The pitch set: semitones up (+) or down (−); 0 is the song's own key. On one of the
  /// slider's steps when that sets it. After [pitchFollowsSpeed] was switched off it is the record pitch
  /// that was heard, exact (0.8× is −3.86) and maybe beyond the slider's ends (0.5× is −12). While that is
  /// on, [pitchHeard] plays instead.
  final double pitchSemitones;

  /// "Pitch follows speed" (design 2026-12-10): like a record, slower sounds lower and faster higher.
  final bool pitchFollowsSpeed;

  /// Set while a sound ("Slowed + reverb") uses the speed: the user's own comes back from here. Null:
  /// [speed] is the user's own. A loan stays while the effects are switched off. A lent 1× is no part
  /// of the sound: the user moved it there, so it stays heard until the own one comes back.
  final SpeedPitchLoan<double>? speedLoan;

  /// As [speedLoan], for the pitch.
  final SpeedPitchLoan<double>? pitchLoan;

  /// As [speedLoan], for [pitchFollowsSpeed]: lent with every speed, and off with a lent pitch. It stays
  /// as long as they do, also while both values are the same: the own one can change.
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

  /// What the sound sets, also while the effects are switched off.
  SoundSpeedPitch get ofSound {
    final lentSpeed = speedLoan?.lent;
    final lentPitch = pitchLoan?.lent;
    final speed = lentSpeed == SpeedPitchTuning.normalSpeed ? null : lentSpeed;
    final isFollowing = followLoan?.lent ?? pitchFollowsSpeed;
    return SoundSpeedPitch(
      speed: speed,
      // Not heard while the pitch follows the speed.
      pitchSemitones: isFollowing || lentPitch == SpeedPitchTuning.normalPitchSemitones
          ? null
          : lentPitch,
      pitchFollowsSpeed: speed != null && isFollowing,
    );
  }

  bool get _hasLentSpeed => (speedLoan?.lent ?? _normalSpeed) != _normalSpeed;
  bool get _hasLentPitch => (pitchLoan?.lent ?? _normalPitch) != _normalPitch;
  static const double _normalSpeed = SpeedPitchTuning.normalSpeed;
  static const int _normalPitch = SpeedPitchTuning.normalPitchSemitones;

  /// The user's own speed, set by hand. While the loans play it ends the speed's loan, and the switch
  /// goes back to the user's own unless a pitch of the sound needs it off; while the effects are off
  /// ([areLoansPlaying] false) the sound keeps its speed.
  SpeedPitch withOwnSpeed(double speed, {bool areLoansPlaying = true}) {
    final loan = speedLoan;
    if (!areLoansPlaying) {
      return _copy(
        speed: speed,
        speedLoan: loan == null ? null : () => (own: speed, lent: loan.lent),
      )._withoutIdleLoans;
    }
    if (speed == this.speed && loan == null) return this;
    final next = _copy(speed: speed, speedLoan: () => null);
    return ofSound.pitchSemitones == null ? next._withOwnSwitch : next;
  }

  /// As [withOwnSpeed], for the pitch. An own switch that is on waits until the loans end: it would
  /// take the pitch set here out of the ear at once.
  SpeedPitch withOwnPitch(double pitchSemitones, {bool areLoansPlaying = true}) {
    final loan = pitchLoan;
    if (!areLoansPlaying) {
      return _copy(
        pitchSemitones: pitchSemitones,
        pitchLoan: loan == null ? null : () => (own: pitchSemitones, lent: loan.lent),
      )._withoutIdleLoans;
    }
    if (pitchSemitones == this.pitchSemitones && loan == null) return this;
    final next = _copy(pitchSemitones: pitchSemitones, pitchLoan: () => null);
    final isSwitchWaiting = ofSound.speed != null || (followLoan?.own ?? false);
    return isSwitchWaiting ? next : next._withOwnSwitch;
  }

  SpeedPitch get _withOwnSwitch =>
      _copy(pitchFollowsSpeed: followLoan?.own, followLoan: () => null);

  /// As [withOwnSpeed], for the switch. Off keeps the pitch that is heard, which can then be moved by
  /// itself (user, 2026-12-23). While the loans play, a pitch of the sound ends with the switch.
  SpeedPitch withOwnPitchFollowsSpeed(bool isOn, {bool areLoansPlaying = true}) {
    // A sound saved without a switch of its own plays with the one that was set until now.
    final lent = followLoan?.lent ?? (_hasLentSpeed || _hasLentPitch ? pitchFollowsSpeed : null);
    final waitingLoan = areLoansPlaying ? null : pitchLoan;
    final ownPitch = pitchFollowsSpeed && !isOn
        ? pitchHeard
        : isOn && areLoansPlaying
        ? pitchLoan?.own
        : null;
    return _copy(
      pitchSemitones: ownPitch,
      pitchLoan: ownPitch == null
          ? null
          : () => waitingLoan == null ? null : (own: ownPitch, lent: waitingLoan.lent),
      pitchFollowsSpeed: isOn,
      followLoan: () => areLoansPlaying || lent == null ? null : (own: isOn, lent: lent),
    )._withoutIdleLoans;
  }

  /// The sound's speed, while the loans play; the switch Pitch follows speed goes with it. 1× takes the
  /// speed out of the sound and is heard.
  SpeedPitch withSoundSpeed(double speed) => _copy(
    speed: speed,
    speedLoan: () => (own: speedLoan?.own ?? this.speed, lent: speed),
    followLoan: () => followLoan ?? (own: pitchFollowsSpeed, lent: pitchFollowsSpeed),
  )._withoutIdleLoans;

  /// As [withSoundSpeed], for the pitch. The pitch no longer follows the speed, so this one is heard.
  SpeedPitch withSoundPitch(double pitchSemitones) => _copy(
    pitchSemitones: pitchSemitones,
    pitchLoan: () => (own: pitchLoan?.own ?? this.pitchSemitones, lent: pitchSemitones),
  )._withSoundSwitch(false);

  /// As [withSoundSpeed], for the switch. Off keeps the pitch that is heard, as the sound's own; on
  /// ends a pitch of the sound.
  SpeedPitch withSoundPitchFollowsSpeed(bool isOn) {
    if (!isOn) return pitchFollowsSpeed ? withSoundPitch(pitchHeard) : _withSoundSwitch(false);
    return _copy(pitchSemitones: pitchLoan?.own, pitchLoan: () => null)._withSoundSwitch(true);
  }

  SpeedPitch _withSoundSwitch(bool isOn) => _copy(
    pitchFollowsSpeed: isOn,
    followLoan: () => (own: followLoan?.own ?? pitchFollowsSpeed, lent: isOn),
  )._withoutIdleLoans;

  /// Without the loans that neither belong to the sound nor hold anything back.
  SpeedPitch get _withoutIdleLoans {
    bool isIdle<T>(SpeedPitchLoan<T>? loan, T normal) =>
        loan?.own == normal && loan?.lent == normal;
    final hasSpeed = !isIdle(speedLoan, SpeedPitchTuning.normalSpeed) && speedLoan != null;
    final hasFollow = hasSpeed || _hasLentPitch || followLoan?.own != followLoan?.lent;
    return _copy(
      speedLoan: hasSpeed ? null : () => null,
      pitchLoan: isIdle(pitchLoan, SpeedPitchTuning.normalPitchSemitones.toDouble())
          ? () => null
          : null,
      followLoan: hasFollow ? null : () => null,
    );
  }

  /// Only the user's own values; every loan ends.
  SpeedPitch get givenBack => SpeedPitch(
    speed: speedLoan?.own ?? speed,
    pitchSemitones: pitchLoan?.own ?? pitchSemitones,
    pitchFollowsSpeed: followLoan?.own ?? pitchFollowsSpeed,
  );

  /// Every loan ends, and what is heard stays as the user's own. What is not heard goes back: a lent
  /// pitch behind the switch, and the switch itself where it makes no difference (at 1×).
  SpeedPitch get settled {
    final heard = SpeedPitch(
      speed: speed,
      pitchSemitones: (pitchFollowsSpeed ? pitchLoan?.own : null) ?? pitchSemitones,
      pitchFollowsSpeed: pitchFollowsSpeed,
    );
    final withOwnSwitch = heard._copy(pitchFollowsSpeed: followLoan?.own);
    return withOwnSwitch.pitchHeard == heard.pitchHeard ? withOwnSwitch : heard;
  }

  /// [sound]'s values as the only loans. They wait until [withLoansPlaying].
  SpeedPitch lentTo(SoundSpeedPitch sound) {
    final own = givenBack;
    final speed = sound.speed;
    final pitchSemitones = sound.pitchSemitones;
    return own._copy(
      speedLoan: speed == null ? null : () => (own: own.speed, lent: speed),
      pitchLoan: pitchSemitones == null
          ? null
          : () => (own: own.pitchSemitones, lent: pitchSemitones),
      followLoan: sound.isNone
          ? null
          : () => (own: own.pitchFollowsSpeed, lent: sound.pitchFollowsSpeed),
    );
  }

  /// The loans of [before] on the user's own values of now. They wait until [withLoansPlaying].
  SpeedPitch withLoansOf(SpeedPitch before) {
    final own = givenBack;
    SpeedPitchLoan<T>? onto<T>(T own, SpeedPitchLoan<T>? loan) =>
        loan == null ? null : (own: own, lent: loan.lent);
    return own._copy(
      speedLoan: () => onto(own.speed, before.speedLoan),
      pitchLoan: () => onto(own.pitchSemitones, before.pitchLoan),
      followLoan: () => onto(own.pitchFollowsSpeed, before.followLoan),
    );
  }

  /// The loans' values, or while the effects are off the user's own. The loans stay.
  SpeedPitch withLoansPlaying(bool isPlaying) => _copy(
    speed: (isPlaying ? speedLoan?.lent : speedLoan?.own) ?? speed,
    pitchSemitones: (isPlaying ? pitchLoan?.lent : pitchLoan?.own) ?? pitchSemitones,
    pitchFollowsSpeed: (isPlaying ? followLoan?.lent : followLoan?.own) ?? pitchFollowsSpeed,
  );

  /// The nearest value the sliders can show: speed on a step from the slowest speed, both inside
  /// [tuning]'s ranges. The pitch keeps its decimals, and may lie beyond the slider's ends as far as
  /// Pitch follows speed can take it.
  SpeedPitch snappedTo(SpeedPitchTuning tuning) {
    final stepCount = ((speed - tuning.minSpeed) / tuning.speedStep).round();
    final steppedSpeed = (tuning.minSpeed + stepCount * tuning.speedStep).clamp(
      tuning.minSpeed,
      tuning.maxSpeed,
    );
    return _copy(
      speed: _withoutFloatNoise(steppedSpeed),
      pitchSemitones: pitchSemitones
          .clamp(
            math.min(tuning.minPitchSemitones, recordPitchOf(tuning.minSpeed)),
            math.max(tuning.maxPitchSemitones, recordPitchOf(tuning.maxSpeed)),
          )
          .toDouble(),
    );
  }

  /// The nearest step of the Pitch slider, counted from 0 st. The same step is always the same number,
  /// so a pitch set back to +0.3 equals the +0.3 that was saved.
  static double steppedPitch(num pitchSemitones, SpeedPitchTuning tuning) => _withoutFloatNoise(
    ((pitchSemitones / tuning.pitchStep).round() * tuning.pitchStep).clamp(
      tuning.minPitchSemitones.toDouble(),
      tuning.maxPitchSemitones.toDouble(),
    ),
  );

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
