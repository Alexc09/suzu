import '../../data/music_map/map_kind.dart';

/// The name on a neighbourhood's sign.
String neighbourhoodName(MapKind kind) => switch (kind) {
  MapKind.calmPiano => 'Calm piano',
  MapKind.stringsAndOrchestra => 'Strings and orchestra',
  MapKind.filmAndGame => 'Film and game music',
  MapKind.ambientAndDrifting => 'Ambient and drifting',
  MapKind.softBallads => 'Soft ballads',
  MapKind.jazzAndAcoustic => 'Jazz and acoustic',
  MapKind.brightPop => 'Bright pop',
  MapKind.danceBeats => 'Dance beats',
  MapKind.loudRock => 'Loud rock',
};
