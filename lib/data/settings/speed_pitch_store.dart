import '../playback/speed_pitch.dart';
import 'key_value_settings.dart';

/// Keeps the speed and pitch across restarts: the design says they stay "until you reset".
class SpeedPitchStore {
  SpeedPitchStore(this._settings);

  final KeyValueSettings _settings;

  static const String speedKey = 'speedPitch.speed';
  static const String pitchSemitonesKey = 'speedPitch.pitchSemitones';

  /// The saved value, or null when none is saved or it is damaged.
  Future<SpeedPitch?> read() async {
    final speed = await _settings.read(speedKey);
    final pitchSemitones = await _settings.read(pitchSemitonesKey);
    if (speed is! num || speed <= 0 || pitchSemitones is! int) return null;
    return SpeedPitch(speed: speed.toDouble(), pitchSemitones: pitchSemitones);
  }

  Future<void> save(SpeedPitch value) => _settings.writeAll({
    speedKey: value.speed,
    pitchSemitonesKey: value.pitchSemitones,
  });
}
