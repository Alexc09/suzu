part of 'tuning.dart';

/// When a song's chords count as a repeating progression (lib/data/chords/progression_finder.dart).
/// Strict on purpose: a wrong name is worse than none.
class ChordProgressionTuning {
  const ChordProgressionTuning({
    this.minShare = 0.45,
    this.minSecondShare = 0.25,
    this.minShareTogether = 0.65,
    this.shortestChordBeats = 1,
    this.longestBreakBeats = 12,
  });

  factory ChordProgressionTuning._read(_Reader r) {
    const d = ChordProgressionTuning();
    return ChordProgressionTuning(
      minShare: r.number('minShare', d.minShare, min: 0.1, max: 1),
      minSecondShare: r.number('minSecondShare', d.minSecondShare, min: 0.1, max: 1),
      minShareTogether: r.number('minShareTogether', d.minShareTogether, min: 0.1, max: 1),
      shortestChordBeats: r.number('shortestChordBeats', d.shortestChordBeats, min: 0, max: 8),
      longestBreakBeats: r.number('longestBreakBeats', d.longestBreakBeats, min: 0, max: 64),
    );
  }

  /// The progression must cover this share of the song's time with chords to show alone.
  final double minShare;

  /// The same for a second one, counted without the first one's chords.
  final double minSecondShare;

  /// Two that each reach [minSecondShare] but not [minShare] show when they cover this share together.
  final double minShareTogether;

  /// A shorter chord is only passing: it counts as part of the chord before it.
  final double shortestChordBeats;

  /// The line under the seek bar keeps a progression over other chords up to this long.
  final double longestBreakBeats;
}
