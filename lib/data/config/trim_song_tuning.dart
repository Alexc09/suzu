part of 'tuning.dart';

/// The Trim song page (lib/features/trim_song/).
class TrimSongTuning {
  const TrimSongTuning({
    this.closestViewSeconds = 5,
    this.previewLastSeconds = 3,
    this.smallStepMs = 100,
    this.bigStepMs = 1000,
    this.decodersPerCore = 3,
    this.maxDecoders = 12,
  });

  factory TrimSongTuning._read(_Reader r) {
    const d = TrimSongTuning();
    return TrimSongTuning(
      closestViewSeconds: r.integer('closestViewSeconds', d.closestViewSeconds, min: 1, max: 60),
      previewLastSeconds: r.integer('previewLastSeconds', d.previewLastSeconds, min: 1, max: 60),
      smallStepMs: r.integer('smallStepMs', d.smallStepMs, min: 10, max: 10000),
      bigStepMs: r.integer('bigStepMs', d.bigStepMs, min: 10, max: 60000),
      decodersPerCore: r.integer('decodersPerCore', d.decodersPerCore, min: 1, max: 8),
      maxDecoders: r.integer('maxDecoders', d.maxDecoders, min: 1, max: 32),
    );
  }

  /// Zoomed in all the way, the waveform shows this many seconds.
  final int closestViewSeconds;

  /// "Play the last 3 s" before the end handle (user's wording, 2026-12-07).
  final int previewLastSeconds;

  /// The fine-adjust steps (±0.1 s and ±1 s). The small step is also a handle's keyboard and
  /// screen-reader step, and the grid a dragged handle snaps to.
  final int smallStepMs;
  final int bigStepMs;

  /// Reading a song for its waveform and checking a cut: decoders side by side per core of the
  /// phone, and at most this many. More than one per core helps: a decoder mostly waits for
  /// Android to pass it each packet (10-minute M4A on the test emulator, 4 cores: 4 decoders
  /// 34-39 s, 12 decoders 7 s).
  final int decodersPerCore;
  final int maxDecoders;
}
