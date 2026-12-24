part of 'tuning.dart';

/// Which songs of the music map live in which neighbourhood (lib/data/music_map/map_kind_rules.dart),
/// the walks over it (map_walk.dart), and how the covers inside a neighbourhood move when one is
/// dragged.
/// Energy is the song's own number, from -1/3 (calm) to 1, not its place on the Calm–Energetic scale.
class MusicMapTuning {
  const MusicMapTuning({
    this.calmPianoBelowEnergy = 0,
    this.quietRockBelowEnergy = 0,
    this.loudAboveEnergy = 0.6,
    this.quietElectronicBelowEnergy = 0.3,
    this.quietBelowEnergy = 0.35,
    this.ambientStyles = defaultAmbientStyles,
    this.balladStyles = defaultBalladStyles,
    this.walkSongs = 60,
    this.walkLeastSongsPerStop = 3,
    this.walkLineGap = 3,
    this.walkLinePoints = 2000,
    this.bubbleFriction = 0.9,
    this.bubblePush = 0.35,
    this.bubbleBounce = 0.6,
    this.bubbleGap = 8,
  });

  factory MusicMapTuning._read(_Reader r) {
    const d = MusicMapTuning();
    double energy(String key, double fallback) => r.number(key, fallback, min: -1, max: 1);
    return MusicMapTuning(
      calmPianoBelowEnergy: energy('calmPianoBelowEnergy', d.calmPianoBelowEnergy),
      quietRockBelowEnergy: energy('quietRockBelowEnergy', d.quietRockBelowEnergy),
      loudAboveEnergy: energy('loudAboveEnergy', d.loudAboveEnergy),
      quietElectronicBelowEnergy: energy(
        'quietElectronicBelowEnergy',
        d.quietElectronicBelowEnergy,
      ),
      quietBelowEnergy: energy('quietBelowEnergy', d.quietBelowEnergy),
      ambientStyles: r.words('ambientStyles', d.ambientStyles),
      balladStyles: r.words('balladStyles', d.balladStyles),
      walkSongs: r.integer('walkSongs', d.walkSongs, min: 20, max: 500),
      walkLeastSongsPerStop: r.integer(
        'walkLeastSongsPerStop',
        d.walkLeastSongsPerStop,
        min: 1,
        max: 10,
      ),
      walkLineGap: r.number('walkLineGap', d.walkLineGap, min: 1, max: 20),
      walkLinePoints: r.integer('walkLinePoints', d.walkLinePoints, min: 100, max: 10000),
      bubbleFriction: r.number('bubbleFriction', d.bubbleFriction, min: 0, max: 0.98),
      bubblePush: r.number('bubblePush', d.bubblePush, min: 0, max: 1),
      bubbleBounce: r.number('bubbleBounce', d.bubbleBounce, min: 0, max: 1),
      bubbleGap: r.number('bubbleGap', d.bubbleGap, min: 0, max: 24),
    );
  }

  /// A piano piece without singing or drums is Calm piano below this, whatever its style (Classical
  /// always is; Jazz and Blues never are).
  final double calmPianoBelowEnergy;

  /// Rock below this is not Loud rock but Soft ballads (sung) or Ambient and drifting.
  final double quietRockBelowEnergy;

  /// An Aggressive song above this is Loud rock, whatever its style (Electronic and Hip Hop stay
  /// Dance beats).
  final double loudAboveEnergy;

  /// Electronic music below this is not Dance beats but Soft ballads (sung) or Ambient and drifting.
  final double quietElectronicBelowEnergy;

  /// Pop and every style without a rule of its own is quiet below this, else Bright pop.
  final double quietBelowEnergy;

  /// Electronic styles that are Ambient and drifting at any energy, sung or not. Full labels, as in
  /// assets/labels/discogs400_styles.json.
  final List<String> ambientStyles;

  /// Styles whose sung songs are Soft ballads at any energy. Full labels too.
  final List<String> balladStyles;

  /// A walk has at most this many songs.
  final int walkSongs;

  /// Every stop of a walk gets at least this many songs when its kind has them.
  final int walkLeastSongsPerStop;

  /// Later stops of a drawn walk are ignored: they would get too few songs.
  int get mostWalkStops => walkSongs ~/ walkLeastSongsPerStop;

  /// A point of the drawn line counts when it is this far from the last one, in dp.
  final double walkLineGap;

  /// At this many points every second one of the drawn line is dropped.
  final int walkLinePoints;

  /// The part of its speed a sliding cover keeps each 1/60 s.
  final double bubbleFriction;

  /// The part of a push that becomes speed.
  final double bubblePush;

  /// The part of its speed that comes back from the edge of the ground.
  final double bubbleBounce;

  /// The smallest gap between two covers, in dp.
  final double bubbleGap;

  static const List<String> defaultAmbientStyles = [
    'Electronic---Ambient',
    'Electronic---Dark Ambient',
    'Electronic---Downtempo',
    'Electronic---New Age',
  ];
  static const List<String> defaultBalladStyles = ['Pop---Ballad'];
}
