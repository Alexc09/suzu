part of 'tuning.dart';

/// Sound mixes and the Home pick.
class MixTuning {
  const MixTuning({
    this.mixCount = 8,
    this.randomSeed = 0,
    this.iterations = 50,
    this.exampleSongCount = 3,
    this.maxExampleSeconds = 600,
    this.duplicateSimilarity = 0.97,
    this.medleyWords = const ['medley'],
    this.calmEnergyBelow = 0.0,
    this.homeMixCount = 2,
    this.minSongs = 3,
    this.recentSongsForCloseness = 5,
    this.lateNightStartHour = 22,
    this.lateNightEndHour = 6,
    this.lateNightCalmBonus = 0.1,
    this.lateNightEnergeticPenalty = 0.1,
    this.shownYesterdayPenalty = 0.15,
    this.guessMinSongs = 5,
  });

  factory MixTuning._read(_Reader r) {
    const d = MixTuning();
    return MixTuning(
      mixCount: r.integer('mixCount', d.mixCount, min: 1, max: 100),
      randomSeed: r.integer('randomSeed', d.randomSeed, min: 0),
      iterations: r.integer('iterations', d.iterations, min: 1, max: 1000),
      exampleSongCount: r.integer('exampleSongCount', d.exampleSongCount, min: 1, max: 10),
      maxExampleSeconds: r.integer('maxExampleSeconds', d.maxExampleSeconds, min: 1),
      duplicateSimilarity: r.number('duplicateSimilarity', d.duplicateSimilarity, min: 0, max: 1),
      medleyWords: r.words('medleyWords', d.medleyWords),
      calmEnergyBelow: r.number('calmEnergyBelow', d.calmEnergyBelow, min: -1, max: 1),
      homeMixCount: r.integer('homeMixCount', d.homeMixCount, min: 0, max: 20),
      minSongs: r.integer('minSongs', d.minSongs, min: 1, max: 10000),
      recentSongsForCloseness: r.integer(
        'recentSongsForCloseness',
        d.recentSongsForCloseness,
        min: 1,
        max: 100,
      ),
      lateNightStartHour: r.integer('lateNightStartHour', d.lateNightStartHour, min: 0, max: 23),
      lateNightEndHour: r.integer('lateNightEndHour', d.lateNightEndHour, min: 0, max: 23),
      lateNightCalmBonus: r.number('lateNightCalmBonus', d.lateNightCalmBonus, min: 0, max: 1),
      lateNightEnergeticPenalty: r.number(
        'lateNightEnergeticPenalty',
        d.lateNightEnergeticPenalty,
        min: 0,
        max: 1,
      ),
      shownYesterdayPenalty: r.number(
        'shownYesterdayPenalty',
        d.shownYesterdayPenalty,
        min: 0,
        max: 1,
      ),
      guessMinSongs: r.integer('guessMinSongs', d.guessMinSongs, min: 1, max: 10000),
    );
  }

  /// k in k-means: how many mixes the library is split into.
  final int mixCount;

  /// Seed of the random generator that picks the first mix centres.
  final int randomSeed;
  final int iterations;

  /// Songs shown as examples (and used in the name) per mix.
  final int exampleSongCount;

  /// Files longer than this are never examples.
  final int maxExampleSeconds;

  /// Two songs at least this similar are never both examples.
  final double duplicateSimilarity;

  /// A file name containing one of these words (any case) is never an example.
  final List<String> medleyWords;

  /// A mix whose mean energy is below this is "Calm", otherwise "Energetic".
  final double calmEnergyBelow;

  /// How many mixes Home shows.
  final int homeMixCount;

  /// A mix with fewer songs than this is shown nowhere (Home, All sound mixes, Search, the car).
  final int minSongs;

  /// Home compares each mix with the mean of this many last-played songs.
  final int recentSongsForCloseness;

  /// Night runs from `lateNightStartHour` up to (not including)
  /// `lateNightEndHour`, past midnight when start > end. At night calm mixes
  /// get a bonus and energetic ones a penalty.
  final int lateNightStartHour;
  final int lateNightEndHour;

  bool isLateNight(int hour) => lateNightStartHour <= lateNightEndHour
      ? hour >= lateNightStartHour && hour < lateNightEndHour
      : hour >= lateNightStartHour || hour < lateNightEndHour;
  final double lateNightCalmBonus;
  final double lateNightEnergeticPenalty;

  /// Subtracted from a mix that Home showed yesterday.
  final double shownYesterdayPenalty;

  /// A style or language shows on a mix only if at least this many of its
  /// songs have it ("Sounds like" chips and the guess line).
  final int guessMinSongs;
}
