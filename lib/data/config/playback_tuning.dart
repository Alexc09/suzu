part of 'tuning.dart';

/// Settings › Playback (lib/features/settings/playback/).
class PlaybackTuning {
  const PlaybackTuning({this.pauseFadeMs = 300});

  factory PlaybackTuning._read(_Reader r) {
    const d = PlaybackTuning();
    return PlaybackTuning(pauseFadeMs: r.integer('pauseFadeMs', d.pauseFadeMs, min: 0, max: 5000));
  }

  /// How long "Fade on pause and play" eases the volume out and in, in milliseconds.
  final int pauseFadeMs;
}
