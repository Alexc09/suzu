import 'package:flutter/foundation.dart';

import '../../platform/models.dart';
import '../playback/speed_pitch.dart';

/// What one sound sets: its effects with their rooms and knobs, and its speed and pitch. Never the
/// equalizer, which belongs to each output.
@immutable
class SoundContent {
  const SoundContent({required this.effects, this.speedPitch = SoundSpeedPitch.none});

  /// Only the effects that are on, with their knobs. [SoundEffects.isOn] says nothing here.
  final SoundEffects effects;
  final SoundSpeedPitch speedPitch;

  @override
  bool operator ==(Object other) =>
      other is SoundContent && other.effects == effects && other.speedPitch == speedPitch;

  @override
  int get hashCode => Object.hash(effects, speedPitch);

  @override
  String toString() => 'SoundContent($effects, $speedPitch)';
}

/// One of "Your sounds" in "EQ & FX".
@immutable
class OwnSound {
  OwnSound({required this.id, required this.name, required this.content})
    : assert(isOwnId(id), 'An own sound has an id of its own kind.');

  /// Every own sound's id starts with this, and no ready-made one's does, so the two never meet.
  static const String idStart = 'own-';

  static bool isOwnId(String id) => id.startsWith(idStart);

  final String id;
  final String name;
  final SoundContent content;

  OwnSound named(String name) => OwnSound(id: id, name: name, content: content);

  OwnSound withContent(SoundContent content) => OwnSound(id: id, name: name, content: content);

  @override
  bool operator ==(Object other) =>
      other is OwnSound && other.id == id && other.name == name && other.content == content;

  @override
  int get hashCode => Object.hash(id, name, content);

  @override
  String toString() => 'OwnSound($id, $name, $content)';
}

/// All of "Your sounds".
@immutable
class OwnSounds {
  const OwnSounds({this.all = const [], this.unread = const []});

  /// The last used (picked or saved) first.
  final List<OwnSound> all;

  /// Saved entries this version can't read (broken, or from a newer one). They are shown nowhere and
  /// saved again as they are, so a newer version still finds them.
  final List<Object?> unread;

  OwnSound? byId(String? id) => all.where((sound) => sound.id == id).firstOrNull;

  int placeOf(String id) => all.indexWhere((sound) => sound.id == id);

  OwnSounds without(String id) => _with([
    for (final sound in all)
      if (sound.id != id) sound,
  ]);

  /// [sound] at [place], also when it was somewhere else before.
  OwnSounds withAt(int place, OwnSound sound) {
    final others = [...without(sound.id).all];
    return _with(others..insert(place.clamp(0, others.length), sound));
  }

  OwnSounds withFirst(OwnSound sound) => withAt(0, sound);

  OwnSounds _with(List<OwnSound> sounds) =>
      OwnSounds(all: List.unmodifiable(sounds), unread: unread);

  @override
  bool operator ==(Object other) =>
      other is OwnSounds && listEquals(other.all, all) && listEquals(other.unread, unread);

  @override
  int get hashCode => Object.hash(Object.hashAll(all), unread.length);
}
