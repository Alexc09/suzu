part of 'tuning.dart';

/// What counts as "a play" for Recently played, Most played, Stats and the AI rows: the song
/// played for at least [countMinSeconds], or for at least [countMinPercent] of its length
/// (so a 40-second song counts after 20 s). Pauses and seeks are left out.
class PlayTuning {
  const PlayTuning({this.countMinSeconds = 30, this.countMinPercent = 50});

  factory PlayTuning._read(_Reader r) {
    const d = PlayTuning();
    return PlayTuning(
      countMinSeconds: r.integer('countMinSeconds', d.countMinSeconds, min: 1, max: 3600),
      countMinPercent: r.integer('countMinPercent', d.countMinPercent, min: 1, max: 100),
    );
  }

  final int countMinSeconds;
  final int countMinPercent;

  int get countMinMs => countMinSeconds * Duration.millisecondsPerSecond;

  /// The rule for one play of a song [durationMs] long; 0 when its length is not known, and then
  /// only [countMinSeconds] counts.
  bool counts({required int playedMs, required int durationMs}) =>
      playedMs >= countMinMs || (durationMs > 0 && playedMs * 100 >= durationMs * countMinPercent);
}
