part of 'tuning.dart';

/// Label counting rules for the Styles tab.
class LabelTuning {
  const LabelTuning({
    this.styleTopGuesses = 3,
    this.styleMinScore = 0.1,
    this.languageMinConfidence = 0.7,
    this.moodMinScore = 0.7,
    this.instrumentTopRank = 3,
    this.instrumentMinScore = 0.3,
  });

  factory LabelTuning._read(_Reader r) {
    const d = LabelTuning();
    return LabelTuning(
      styleTopGuesses: r.integer('styleTopGuesses', d.styleTopGuesses, min: 1, max: 3),
      styleMinScore: r.number('styleMinScore', d.styleMinScore, min: 0, max: 1),
      languageMinConfidence: r.number(
        'languageMinConfidence',
        d.languageMinConfidence,
        min: 0,
        max: 1,
      ),
      moodMinScore: r.number('moodMinScore', d.moodMinScore, min: 0, max: 1),
      instrumentTopRank: r.integer('instrumentTopRank', d.instrumentTopRank, min: 1, max: 40),
      instrumentMinScore: r.number('instrumentMinScore', d.instrumentMinScore, min: 0, max: 1),
    );
  }

  /// A song counts under a style that is among its first this-many guesses…
  final int styleTopGuesses;

  /// …with at least this score.
  final double styleMinScore;

  /// A language shows only for sung songs with at least this confidence.
  final double languageMinConfidence;

  /// A mood shows from this score (the strongest of the first four always shows).
  final double moodMinScore;

  /// An Instrument tag shows when its label is among the song's this-many
  /// highest of the 40 instrument scores…
  final int instrumentTopRank;

  /// …and scores at least this.
  final double instrumentMinScore;
}
