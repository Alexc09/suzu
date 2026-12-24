part of 'tuning.dart';

/// Which styles have a neighbourhood of their own on the music map
/// (lib/data/music_map/map_parts_choice.dart), the walks over the map (map_walk.dart), and how the
/// covers inside a neighbourhood move when one is dragged.
class MusicMapTuning {
  const MusicMapTuning({
    this.mostNeighbourhoods = 24,
    this.partFromSongs = 3,
    this.partFromShare = 0.03,
    this.partStaysFromSongs = 2,
    this.partStaysFromShare = 0.02,
    this.partSwapTimes = 3,
    this.splitMostNotYetShare = 0.1,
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
    return MusicMapTuning(
      mostNeighbourhoods: r.integer('mostNeighbourhoods', d.mostNeighbourhoods, min: 15, max: 59),
      partFromSongs: r.integer('partFromSongs', d.partFromSongs, min: 1, max: 10000),
      partFromShare: r.number('partFromShare', d.partFromShare, min: 0, max: 1),
      partStaysFromSongs: r.integer('partStaysFromSongs', d.partStaysFromSongs, min: 1, max: 10000),
      partStaysFromShare: r.number('partStaysFromShare', d.partStaysFromShare, min: 0, max: 1),
      partSwapTimes: r.number('partSwapTimes', d.partSwapTimes, min: 1.1, max: 100),
      splitMostNotYetShare: r.number(
        'splitMostNotYetShare',
        d.splitMostNotYetShare,
        min: 0,
        max: 1,
      ),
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

  /// The town has at most this many neighbourhoods. Every genre with songs outside the parts that
  /// show has one, parts (single styles) get the places that are left. At least 15: 14 genres and
  /// "Other music".
  final int mostNeighbourhoods;

  /// A part can show from this many songs on, if they are also [partFromShare] of the songs on the
  /// map.
  final int partFromSongs;
  final double partFromShare;

  /// A part that shows goes back into its genre below this many songs, or below [partStaysFromShare]
  /// of the songs on the map.
  final int partStaysFromSongs;
  final double partStaysFromShare;

  /// When the town is full, a waiting part takes the place of the smallest one that shows if it has
  /// this many times its songs. More than 1, or two equal parts would take turns.
  final double partSwapTimes;

  /// While more than this share of the songs is not analysed yet, the parts that show stay as they
  /// are.
  final double splitMostNotYetShare;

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
}
