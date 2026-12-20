import '../../platform/models.dart';
import '../config/tuning.dart';
import '../playback/speed_pitch.dart';
import 'own_sound.dart';
import 'sound_effect.dart';

/// "Your sounds" in the settings file and in a backup (docs/backup-format.md). New data goes in new
/// optional keys; a change that an older app would play wrongly raises [_version], and that app then
/// leaves the sound out.
const int _version = 1;

const int _mostAmount = 100;

List<Object?> ownSoundsToJson(OwnSounds sounds) => [
  for (final sound in sounds.all) _toJson(sound),
  ...sounds.unread,
];

Map<String, Object?> _toJson(OwnSound sound) {
  final OwnSound(:id, :name, content: SoundContent(:effects, :speedPitch)) = sound;
  return {
    'version': _version,
    'id': id,
    'name': name,
    'effects': {
      for (final effect in SoundEffect.values)
        if (effect.amountIn(effects) != 0) effect.name: effect.amountIn(effects),
    },
    if (effects.reverb != 0) 'room': effects.room.name,
    if (effects.settings.isNotEmpty)
      'settings': {for (final MapEntry(:key, :value) in effects.settings.entries) key.name: value},
    'speed': ?speedPitch.speed,
    'pitchSemitones': ?speedPitch.pitchSemitones,
    if (speedPitch.pitchFollowsSpeed) 'pitchFollowsSpeed': true,
  };
}

/// Null when [json] is no list of sounds at all. One broken or newer sound is left out of
/// [OwnSounds.all] and never takes the others with it.
OwnSounds? ownSoundsFromJson(Object? json) {
  if (json is! List) return null;
  final sounds = <String, OwnSound>{};
  final unread = <Object?>[];
  for (final entry in json) {
    final sound = _fromJson(entry);
    if (sound == null || sounds.containsKey(sound.id)) {
      unread.add(entry);
    } else {
      sounds[sound.id] = sound;
    }
  }
  return OwnSounds(all: List.unmodifiable(sounds.values), unread: List.unmodifiable(unread));
}

/// Null for a sound this version can't play as it was meant: a part it does not know counts too.
OwnSound? _fromJson(Object? json) {
  if (json is! Map) return null;
  final id = json['id'];
  final name = json['name'];
  if (json['version'] != _version || id is! String || name is! String) return null;
  if (!OwnSound.isOwnId(id) || name.trim().isEmpty) return null;
  final effects = _effectsFrom(json);
  final speedPitch = _speedPitchFrom(json);
  if (effects == null || speedPitch == null) return null;
  return OwnSound(
    id: id,
    name: name,
    content: SoundContent(effects: effects, speedPitch: speedPitch),
  );
}

SoundEffects? _effectsFrom(Map<Object?, Object?> json) {
  final amounts = json['effects'];
  final settings = json['settings'] ?? const <String, Object?>{};
  final room = ReverbRoom.values.asNameMap()[json['room'] ?? ReverbRoom.stage.name];
  if (amounts is! Map || settings is! Map || room == null) return null;
  var effects = SoundEffects(room: room);
  for (final MapEntry(:key, value: amount) in amounts.entries) {
    final effect = SoundEffect.values.asNameMap()[key];
    if (effect == null || amount is! int || amount.abs() > _mostAmount) return null;
    if (amount < 0 && effect != SoundEffect.stereoWidth) return null;
    effects = effect.withAmount(effects, amount);
  }
  final knobs = <EffectSetting, double>{};
  for (final MapEntry(:key, :value) in settings.entries) {
    final setting = EffectSetting.values.asNameMap()[key];
    if (setting == null || value is! num || !value.isFinite) return null;
    knobs[setting] = value.toDouble();
  }
  return effects.copyWith(settings: Map.unmodifiable(knobs));
}

SoundSpeedPitch? _speedPitchFrom(Map<Object?, Object?> json) {
  final speed = json['speed'];
  final pitch = json['pitchSemitones'];
  final isFollowing = json['pitchFollowsSpeed'] ?? false;
  if (speed is! num? || pitch is! num? || isFollowing is! bool) return null;
  if (speed != null && !(speed.isFinite && speed > 0)) return null;
  if (pitch != null && !pitch.isFinite) return null;
  // As in SoundSpeedPitch: a pitch that follows the speed needs one, and is the only pitch.
  if (isFollowing && (speed == null || pitch != null)) return null;
  return SoundSpeedPitch(
    speed: speed == SpeedPitchTuning.normalSpeed ? null : speed?.toDouble(),
    pitchSemitones: pitch == SpeedPitchTuning.normalPitchSemitones ? null : pitch?.toDouble(),
    pitchFollowsSpeed: isFollowing && speed != SpeedPitchTuning.normalSpeed,
  );
}
