import 'models.dart';

/// The sound effects, kept and played by the Kotlin playback service, also without Flutter.
abstract interface class EffectsService {
  /// Read it again after a restored backup: that replaces the effects.
  Future<SoundEffects> read();

  /// Plays with [effects] at once and keeps them. One call per change, also many per second during
  /// a drag.
  Future<void> save(SoundEffects effects);

  /// Done once the effects that play are on the disk, up to half a second after [save]. Fails when they
  /// could not be written: they play on, and the next [save] writes them too.
  Future<void> whenSaved();

  /// Whether the playing song is mono (the last one's answer while nothing plays). A new listener
  /// gets the last value at once. Two equal channels are found out after about 3 seconds of sound.
  Stream<bool> get isSongMono;
}
