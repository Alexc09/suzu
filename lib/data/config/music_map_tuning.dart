part of 'tuning.dart';

/// Which songs of the music map live in which neighbourhood (lib/data/music_map/map_kind_rules.dart).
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

  static const List<String> defaultAmbientStyles = [
    'Electronic---Ambient',
    'Electronic---Dark Ambient',
    'Electronic---Downtempo',
    'Electronic---New Age',
  ];
  static const List<String> defaultBalladStyles = ['Pop---Ballad'];
}
