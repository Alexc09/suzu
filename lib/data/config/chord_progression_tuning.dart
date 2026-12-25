part of 'tuning.dart';

/// When a song's chords count as a repeating progression (lib/data/chords/progression_finder.dart).
/// Strict on purpose: a wrong name is worse than none.
class ChordProgressionTuning {
  const ChordProgressionTuning({
    this.minShare = 0.45,
    this.minSecondShare = 0.25,
    this.minShareTogether = 0.65,
    this.phraseMinRounds = 4,
    this.phraseMinShare = 0.2,
    this.longPhraseMinShare = 0.1,
    this.shortestChordBeats = 1,
    this.longestBreakBeats = 12,
  });

  factory ChordProgressionTuning._read(_Reader r) {
    const d = ChordProgressionTuning();
    return ChordProgressionTuning(
      minShare: r.number('minShare', d.minShare, min: 0.1, max: 1),
      minSecondShare: r.number('minSecondShare', d.minSecondShare, min: 0.1, max: 1),
      minShareTogether: r.number('minShareTogether', d.minShareTogether, min: 0.1, max: 1),
      phraseMinRounds: r.integer('phraseMinRounds', d.phraseMinRounds, min: 1, max: 100),
      phraseMinShare: r.number('phraseMinShare', d.phraseMinShare, min: 0.05, max: 1),
      longPhraseMinShare: r.number('longPhraseMinShare', d.longPhraseMinShare, min: 0.05, max: 1),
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

  /// When no loop shows, a named progression that comes back with other chords in between shows from
  /// this many whole rounds on, if they cover [phraseMinShare] of the song's time with chords.
  final int phraseMinRounds;
  final double phraseMinShare;

  /// The same as [phraseMinShare] for one of 4 or more chords, which hardly ever comes back by chance.
  final double longPhraseMinShare;

  /// A shorter chord is only passing: it counts as part of the chord before it.
  final double shortestChordBeats;

  /// The line under the seek bar keeps a progression over other chords up to this long.
  final double longestBreakBeats;
}
