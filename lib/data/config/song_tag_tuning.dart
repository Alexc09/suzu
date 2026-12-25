part of 'tuning.dart';

/// The words for a song's AI tags (spec §0 "Energy", §4.14, §6.2–6.5).
class SongTagTuning {
  const SongTagTuning({
    this.styleSureFrom = 0.40,
    this.styleMaybeFrom = 0.20,
    this.tempoMediumFromBpm = 90,
    this.tempoFastFromBpm = 130,
    this.energyCalmBelow = 0.0,
    this.energyEnergeticAbove = 0.25,
    this.matchVeryCloseFrom = 0.85,
    this.matchCloseFrom = 0.70,
  });

  factory SongTagTuning._read(_Reader r) {
    const d = SongTagTuning();
    return SongTagTuning(
      styleSureFrom: r.number('styleSureFrom', d.styleSureFrom, min: 0, max: 1),
      styleMaybeFrom: r.number('styleMaybeFrom', d.styleMaybeFrom, min: 0, max: 1),
      tempoMediumFromBpm: r.number('tempoMediumFromBpm', d.tempoMediumFromBpm, min: 1, max: 400),
      tempoFastFromBpm: r.number('tempoFastFromBpm', d.tempoFastFromBpm, min: 1, max: 400),
      energyCalmBelow: r.number('energyCalmBelow', d.energyCalmBelow, min: -1, max: 1),
      energyEnergeticAbove: r.number(
        'energyEnergeticAbove',
        d.energyEnergeticAbove,
        min: -1,
        max: 1,
      ),
      matchVeryCloseFrom: r.number('matchVeryCloseFrom', d.matchVeryCloseFrom, min: 0, max: 1),
      matchCloseFrom: r.number('matchCloseFrom', d.matchCloseFrom, min: 0, max: 1),
    );
  }

  /// Top style score from which the style is "Sounds like: …" (sure)…
  final double styleSureFrom;

  /// …and from which it is "Maybe …"; below it, "Style: unsure".
  final double styleMaybeFrom;

  /// Tempo is "slow" below this BPM…
  final double tempoMediumFromBpm;

  /// …"medium" below this one, and "fast" from it.
  final double tempoFastFromBpm;

  /// Energy = (danceability + happy + aggressive)/3 − relaxed/3. "Calm" below
  /// this…
  final double energyCalmBelow;

  /// …"Energetic" above this, "Steady" in between.
  final double energyEnergeticAbove;

  /// More like this: "Very close match" from this similarity…
  final double matchVeryCloseFrom;

  /// …"Close match" from this one, "Loosely similar" below it.
  final double matchCloseFrom;
}
