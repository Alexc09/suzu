/// The neighbourhoods of the music map: the [nine] kinds of music, then the parts of them that can
/// have a neighbourhood of their own (map_parts.dart). Code that means the nine kinds uses [nine],
/// not [values].
///
/// The names are saved (the list that is playing, the stops of a walk, the parts that show): never
/// rename one. New ones go at the end: the order takes part in the town's layout.
enum MapKind {
  calmPiano,
  stringsAndOrchestra,
  filmAndGame,
  ambientAndDrifting,
  softBallads,
  jazzAndAcoustic,
  brightPop,
  danceBeats,
  loudRock,

  // Film and game music.
  musicals(filmAndGame),

  // Strings and orchestra.
  baroque(stringsAndOrchestra),
  opera(stringsAndOrchestra),
  choir(stringsAndOrchestra),

  // Ambient and drifting.
  newAge(ambientAndDrifting),
  chillout(ambientAndDrifting),
  darkAmbient(ambientAndDrifting),
  instrumentalRock(ambientAndDrifting),

  // Soft ballads.
  kpopBallads(softBallads),
  jpopBallads(softBallads),
  rockBallads(softBallads),
  slowSoulAndRnb(softBallads),
  latinBallads(softBallads),

  // Jazz and acoustic.
  blues(jazzAndAcoustic),
  folk(jazzAndAcoustic),
  country(jazzAndAcoustic),
  worldMusic(jazzAndAcoustic),
  bossaNova(jazzAndAcoustic),
  swing(jazzAndAcoustic),
  jazzFusion(jazzAndAcoustic),

  // Bright pop.
  jpop(brightPop),
  kpop(brightPop),
  indiePop(brightPop),
  bollywood(brightPop),
  schlager(brightPop),
  soulAndRnb(brightPop),
  funkAndDisco(brightPop),
  reggaeton(brightPop),
  brazilianMusic(brightPop),
  latin(brightPop),
  reggae(brightPop),
  childrensSongs(brightPop),

  // Dance beats.
  house(danceBeats),
  techno(danceBeats),
  trance(danceBeats),
  drumAndBass(danceBeats),
  dubstepAndGarage(danceBeats),
  hardstyleAndHardcore(danceBeats),
  eurodance(danceBeats),
  disco(danceBeats),
  synthPop(danceBeats),
  trap(danceBeats),
  hipHop(danceBeats),

  // Loud rock.
  heavyMetal(loudRock),
  punk(loudRock),
  indieRock(loudRock),
  alternativeRock(loudRock),
  classicRock(loudRock),
  newWave(loudRock),
  rockAndRoll(loudRock);

  const MapKind([this._base]);

  final MapKind? _base;

  /// The kind this is a part of; a kind's base is the kind itself.
  MapKind get base => _base ?? this;

  bool get isPart => _base != null;

  /// The kinds of music every song is sorted into first (`mapKindOf`).
  static const nine = [
    calmPiano,
    stringsAndOrchestra,
    filmAndGame,
    ambientAndDrifting,
    softBallads,
    jazzAndAcoustic,
    brightPop,
    danceBeats,
    loudRock,
  ];
}
