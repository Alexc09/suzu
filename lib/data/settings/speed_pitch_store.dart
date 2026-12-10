import '../playback/speed_pitch.dart';
import 'key_value_settings.dart';

/// Keeps the speed and pitch across restarts: the design says they stay "until you reset".
class SpeedPitchStore {
  SpeedPitchStore(this._settings);

  final KeyValueSettings _settings;

  static const String speedKey = 'speedPitch.speed';
  static const String pitchSemitonesKey = 'speedPitch.pitchSemitones';

  static const String ownSpeedKey = 'speedPitch.ownSpeed';
  static const String lentSpeedKey = 'speedPitch.lentSpeed';
  static const String ownPitchKey = 'speedPitch.ownPitchSemitones';
  static const String lentPitchKey = 'speedPitch.lentPitchSemitones';

  /// The saved value, or null when none is saved or it is damaged.
  Future<SpeedPitch?> read() async {
    final speed = await _settings.read(speedKey);
    final pitchSemitones = await _settings.read(pitchSemitonesKey);
    // A number of any kind: whole semitones were saved as ints before the record pitch.
    if (speed is! num || speed <= 0 || pitchSemitones is! num) return null;
    final ownSpeed = await _settings.read(ownSpeedKey);
    final lentSpeed = await _settings.read(lentSpeedKey);
    final ownPitch = await _settings.read(ownPitchKey);
    final lentPitch = await _settings.read(lentPitchKey);
    return SpeedPitch(
      speed: speed.toDouble(),
      pitchSemitones: pitchSemitones.toDouble(),
      speedLoan: ownSpeed is num && ownSpeed > 0 && lentSpeed is num && lentSpeed > 0
          ? (own: ownSpeed.toDouble(), lent: lentSpeed.toDouble())
          : null,
      pitchLoan: ownPitch is num && lentPitch is num
          ? (own: ownPitch.toDouble(), lent: lentPitch.toDouble())
          : null,
    );
  }

  /// One write, so the user's own values are never lost while others play.
  Future<void> save(SpeedPitch value) => _settings.writeAll({
    speedKey: value.speed,
    pitchSemitonesKey: value.pitchSemitones,
    ownSpeedKey: value.speedLoan?.own,
    lentSpeedKey: value.speedLoan?.lent,
    ownPitchKey: value.pitchLoan?.own,
    lentPitchKey: value.pitchLoan?.lent,
  });
}
