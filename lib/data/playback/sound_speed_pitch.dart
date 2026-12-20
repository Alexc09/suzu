part of 'speed_pitch.dart';

/// The speed and pitch that belong to a sound of "EQ & FX" (a ready-made one, or the tiles Speed and
/// Pitch). 1× and 0 st are never part of a sound: those are null here.
@immutable
class SoundSpeedPitch {
  const SoundSpeedPitch({this.speed, this.pitchSemitones, this.pitchFollowsSpeed = false})
    : assert(!pitchFollowsSpeed || (speed != null && pitchSemitones == null));

  static const SoundSpeedPitch none = SoundSpeedPitch();

  final double? speed;

  /// A pitch of its own; null while it follows [speed].
  final double? pitchSemitones;

  /// Goes with [speed]: a sound that sets no speed leaves the user's own switch.
  final bool pitchFollowsSpeed;

  /// The pitch it plays, or null when it sets none.
  double? get pitchHeard => pitchFollowsSpeed ? SpeedPitch.recordPitchOf(speed!) : pitchSemitones;

  bool get isNone => speed == null && pitchSemitones == null;

  @override
  bool operator ==(Object other) =>
      other is SoundSpeedPitch &&
      other.speed == speed &&
      other.pitchSemitones == pitchSemitones &&
      other.pitchFollowsSpeed == pitchFollowsSpeed;

  @override
  int get hashCode => Object.hash(speed, pitchSemitones, pitchFollowsSpeed);

  @override
  String toString() =>
      'SoundSpeedPitch($speed×, $pitchSemitones st${pitchFollowsSpeed ? ', follows speed' : ''})';
}
