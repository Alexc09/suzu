part of 'tuning.dart';

/// When a song's chords count as a repeating progression (lib/data/chords/progression_finder.dart).
/// Strict on purpose: a wrong name is worse than none.
class ChordProgressionTuning {
  const ChordProgressionTuning({
    this.minShare = 0.45,
    this.minSecondShare = 0.25,
    this.shortestChordBeats = 1,
  });

  factory ChordProgressionTuning._read(_Reader r) {
    const d = ChordProgressionTuning();
    return ChordProgressionTuning(
      minShare: r.number('minShare', d.minShare, min: 0.1, max: 1),
      minSecondShare: r.number('minSecondShare', d.minSecondShare, min: 0.1, max: 1),
      shortestChordBeats: r.number('shortestChordBeats', d.shortestChordBeats, min: 0, max: 8),
    );
  }

  /// The progression must cover this share of the song's time with chords.
  final double minShare;

  /// The same for a second one, counted without the first one's chords.
  final double minSecondShare;

  /// A shorter chord is only passing: it counts as part of the chord before it.
  final double shortestChordBeats;
}
