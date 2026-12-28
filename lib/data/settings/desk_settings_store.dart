import 'package:flutter/foundation.dart';

import 'key_value_settings.dart';

/// What "Suzu on your desk" remembers.
@immutable
class DeskSettings {
  const DeskSettings({this.sceneId, this.dimsAtNight = true, this.isHintSeen = false});

  /// The scene shown last. Null before the first choice; a scene that this app does not know, as
  /// from the backup of a newer one, stays saved until another is chosen.
  final String? sceneId;

  /// "Dim at night".
  final bool dimsAtNight;

  /// Whether "Swipe sideways for another scene" was shown.
  final bool isHintSeen;

  DeskSettings copyWith({String? sceneId, bool? dimsAtNight, bool? isHintSeen}) => DeskSettings(
    sceneId: sceneId ?? this.sceneId,
    dimsAtNight: dimsAtNight ?? this.dimsAtNight,
    isHintSeen: isHintSeen ?? this.isHintSeen,
  );

  @override
  bool operator ==(Object other) =>
      other is DeskSettings &&
      other.sceneId == sceneId &&
      other.dimsAtNight == dimsAtNight &&
      other.isHintSeen == isHintSeen;

  @override
  int get hashCode => Object.hash(sceneId, dimsAtNight, isHintSeen);
}

/// Saves [DeskSettings]. Backed up like every other setting.
class DeskSettingsStore {
  DeskSettingsStore(this._settings);

  final KeyValueSettings _settings;

  static const String sceneKey = 'desk.scene';
  static const String dimAtNightKey = 'desk.dimAtNight';
  static const String hintSeenKey = 'desk.hintSeen';

  /// A missing or damaged value reads as the standard one.
  Future<DeskSettings> read() async {
    final sceneId = await _settings.read(sceneKey);
    return DeskSettings(
      sceneId: sceneId is String ? sceneId : null,
      dimsAtNight: await _settings.read(dimAtNightKey) != false,
      isHintSeen: await _settings.read(hintSeenKey) == true,
    );
  }

  Future<void> saveScene(String sceneId) => _settings.write(sceneKey, sceneId);

  Future<void> saveDimsAtNight(bool dimsAtNight) => _settings.write(dimAtNightKey, dimsAtNight);

  Future<void> saveHintSeen() => _settings.write(hintSeenKey, true);
}
