import 'models.dart';

/// Given to [SoundService.saveMeasuredLoudness] for a song whose loudness no longer holds.
const double forgottenLoudness = double.nan;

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

  /// Every output's settings as Kotlin keeps them (`{"version": 1, "outputs": [...], "effects": {...}}`),
  /// with the effects, for a backup. Dart does not look inside.
  Future<Map<String, Object?>> exportSettings();

  /// Replaces every output's settings and the effects (off when [settings] has none) with [settings] from [exportSettings] (a restore) and plays
  /// the active output's at once. Throws a `PlatformException` (`invalid-sound-settings`) for
  /// something that is not such settings; nothing changes then.
  Future<void> importSettings(Map<String, Object?> settings);

  /// Gives the player the measured loudness (LUFS) of many songs at once, by MediaStore id (a
  /// restore). [forgottenLoudness] removes a song's. Songs the phone measures itself are saved by
  /// Kotlin, without Dart.
  Future<void> saveMeasuredLoudness(Map<int, double> lufsByMediaStoreId);

  /// Gives the player every song's BPM by MediaStore id, in place of the ones it had.
  Future<void> replaceSongTempos(Map<int, double> bpmByMediaStoreId);

  /// How loud a song is and what levelling does to it on the output in use, worked out by the
  /// player's own rules, whether the song plays or not. Null when its file can't be read.
  Future<LevelledSong?> levelledSong({required int songId, required int mediaStoreId});

  /// Sent when the answers of [levelledSong] may be different: another output, switch, target or
  /// measurement, or the player started a song. The MediaStore id of the only song it is about
  /// (measured, failed or queued again); null when it may be any song.
  Stream<int?> get levellingChanges;
}
