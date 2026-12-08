import 'models.dart';

/// The sound engine's settings, kept per output by the Kotlin playback service. Dart reads them,
/// edits a copy and sends each change; Kotlin saves it and applies it at once if that output
/// plays now.
abstract interface class SoundService {
  /// Every known output and the one that plays now.
  Future<SoundState> read();

  /// Sent when the output changes or a new device connects.
  Stream<SoundState> get states;

  /// Saves [output]'s settings (one call per change). Clears its "new" mark, and brings back an
  /// output that was forgotten (for Undo).
  Future<void> save(SoundOutput output);

  /// Forgets a Bluetooth or other device and its settings. Throws for Phone speaker, Wired, USB
  /// and the output that plays now.
  Future<void> forget(String outputId);

  /// Every output's settings as Kotlin keeps them (`{"version": 1, "outputs": [...]}`), for a
  /// backup. Dart does not look inside.
  Future<Map<String, Object?>> exportSettings();

  /// Replaces every output's settings with [settings] from [exportSettings] (a restore) and plays
  /// the active output's at once. Throws a `PlatformException` (`invalid-sound-settings`) for
  /// something that is not such settings; nothing changes then.
  Future<void> importSettings(Map<String, Object?> settings);

  /// Gives the player the measured loudness (LUFS) of many songs at once, by MediaStore id (a
  /// restore). Songs the phone measures itself are saved by Kotlin, without Dart.
  Future<void> saveMeasuredLoudness(Map<int, double> lufsByMediaStoreId);
}
