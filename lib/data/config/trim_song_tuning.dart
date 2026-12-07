part of 'tuning.dart';

/// The Trim song page (lib/features/trim_song/).
class TrimSongTuning {
  const TrimSongTuning({
    this.closestViewSeconds = 5,
    this.previewLastSeconds = 3,
    this.smallStepMs = 100,
    this.bigStepMs = 1000,
  });

  factory TrimSongTuning._read(_Reader r) {
    const d = TrimSongTuning();
    return TrimSongTuning(
      closestViewSeconds: r.integer('closestViewSeconds', d.closestViewSeconds, min: 1, max: 60),
      previewLastSeconds: r.integer('previewLastSeconds', d.previewLastSeconds, min: 1, max: 60),
      smallStepMs: r.integer('smallStepMs', d.smallStepMs, min: 10, max: 10000),
      bigStepMs: r.integer('bigStepMs', d.bigStepMs, min: 10, max: 60000),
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
}
