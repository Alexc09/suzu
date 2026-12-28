/// How loud the sound is that is heard now, for pictures that move with the music.
abstract interface class SoundLevelsService {
  /// Twelve bands from low (50 Hz) to high (14 kHz), each 0 to 1, about 20 times a second while
  /// music plays; nothing while it is paused. The sound is measured only while somebody listens, so
  /// listen only while the picture can be seen. Always the same stream; many may listen.
  ///
  /// Null on a platform that can't tell.
  Stream<List<double>>? get levels;
}

/// For the platforms that don't measure the sound (yet).
class NoSoundLevelsService implements SoundLevelsService {
  const NoSoundLevelsService();

  @override
  Stream<List<double>>? get levels => null;
}
