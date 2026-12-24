import 'package:flutter/foundation.dart';

import '../logic/labels.dart';
import 'map_kind.dart';

/// Instead of a list of styles: every style of the group that no other part of the same kind names.
@visibleForTesting
const wholeGroup = <String>{};

/// The styles of each part, by style group, spelled as in `assets/labels/discogs400_styles.json`.
/// One style can be in parts of several kinds: a quiet K-pop song is in Soft ballads, a lively one in
/// Bright pop. Within a kind it is in one part at most; what no part names stays in the kind.
@visibleForTesting
const stylesOfParts = <MapKind, Map<String, Set<String>>>{
  MapKind.musicals: {
    'Stage & Screen': {'Musical'},
  },
  MapKind.baroque: {
    'Classical': {'Baroque'},
  },
  MapKind.opera: {
    'Classical': {'Opera'},
  },
  MapKind.choir: {
    'Classical': {'Choral'},
  },
  MapKind.newAge: {
    'Electronic': {'New Age'},
  },
  MapKind.chillout: {
    'Electronic': {'Acid Jazz', 'Chillwave', 'Downtempo', 'Future Jazz', 'Trip Hop', 'Vaporwave'},
  },
  MapKind.darkAmbient: {
    'Electronic': {'Dark Ambient', 'Drone', 'Dungeon Synth'},
  },
  MapKind.instrumentalRock: {'Rock': wholeGroup},
  MapKind.kpopBallads: {
    'Pop': {'K-pop'},
  },
  MapKind.jpopBallads: {
    'Pop': {'City Pop', 'J-pop', 'Kayōkyoku'},
  },
  MapKind.rockBallads: {'Rock': wholeGroup},
  MapKind.slowSoulAndRnb: {'Funk / Soul': wholeGroup},
  MapKind.latinBallads: {'Latin': wholeGroup},
  MapKind.blues: {'Blues': wholeGroup},
  MapKind.folk: {
    'Folk, World, & Country': {'Celtic', 'Folk', 'Nordic'},
  },
  MapKind.country: {
    'Folk, World, & Country': {'Bluegrass', 'Cajun', 'Country', 'Hillbilly', 'Honky Tonk'},
  },
  MapKind.worldMusic: {
    'Folk, World, & Country': {
      'African',
      'Canzone Napoletana',
      'Catalan Music',
      'Fado',
      'Flamenco',
      'Highlife',
      'Hindustani',
      'Indian Classical',
      'Laïkó',
      'Pacific',
      'Polka',
      'Raï',
      'Romani',
      'Soukous',
      'Séga',
      'Volksmusik',
      'Zouk',
      'Éntekhno',
    },
  },
  MapKind.bossaNova: {
    'Jazz': {'Bossa Nova'},
    'Latin': {'Bossanova'},
  },
  MapKind.swing: {
    'Jazz': {'Big Band', 'Dixieland', 'Gypsy Jazz', 'Ragtime', 'Swing'},
  },
  MapKind.jazzFusion: {
    'Jazz': {'Fusion', 'Jazz-Funk', 'Jazz-Rock'},
  },
  MapKind.jpop: {
    'Pop': {'City Pop', 'J-pop', 'Kayōkyoku'},
  },
  MapKind.kpop: {
    'Pop': {'K-pop'},
  },
  MapKind.indiePop: {
    'Pop': {'Indie Pop'},
  },
  MapKind.bollywood: {
    'Pop': {'Bollywood'},
  },
  MapKind.schlager: {
    'Pop': {'Schlager'},
  },
  MapKind.soulAndRnb: {
    'Funk / Soul': {
      'Contemporary R&B',
      'Gospel',
      'Neo Soul',
      'New Jack Swing',
      'Rhythm & Blues',
      'Soul',
      'Swingbeat',
      'UK Street Soul',
    },
  },
  MapKind.funkAndDisco: {
    'Funk / Soul': {'Afrobeat', 'Boogie', 'Disco', 'Free Funk', 'Funk', 'P.Funk', 'Psychedelic'},
  },
  MapKind.reggaeton: {
    'Latin': {'Reggaeton'},
  },
  MapKind.brazilianMusic: {
    'Latin': {'Baião', 'Batucada', 'Bossanova', 'Forró', 'MPB', 'Samba'},
  },
  MapKind.latin: {'Latin': wholeGroup},
  MapKind.reggae: {'Reggae': wholeGroup},
  MapKind.childrensSongs: {"Children's": wholeGroup},
  MapKind.house: {
    'Electronic': {
      'Acid House',
      'Deep House',
      'Electro House',
      'Garage House',
      'Ghetto House',
      'Hip-House',
      'House',
      'Italo House',
      'Progressive House',
      'Tech House',
      'Tribal House',
      'Tropical House',
    },
  },
  MapKind.techno: {
    'Electronic': {
      'Acid',
      'Deep Techno',
      'Dub Techno',
      'Hard Techno',
      'Minimal',
      'Minimal Techno',
      'Schranz',
      'Techno',
    },
  },
  MapKind.trance: {
    'Electronic': {
      'Goa Trance',
      'Hard Trance',
      'Progressive Trance',
      'Psy-Trance',
      'Tech Trance',
      'Trance',
    },
  },
  MapKind.drumAndBass: {
    'Electronic': {'Breakcore', 'Drum n Bass', 'Halftime', 'Jungle'},
  },
  MapKind.dubstepAndGarage: {
    'Electronic': {'Bassline', 'Dubstep', 'Speed Garage', 'UK Garage'},
  },
  MapKind.hardstyleAndHardcore: {
    'Electronic': {
      'Donk',
      'Gabber',
      'Happy Hardcore',
      'Hard House',
      'Hardcore',
      'Hardstyle',
      'Jumpstyle',
      'Makina',
      'Speedcore',
    },
  },
  MapKind.eurodance: {
    'Electronic': {'Euro House', 'Eurobeat', 'Eurodance', 'Hands Up', 'Hi NRG', 'Italodance'},
  },
  MapKind.disco: {
    'Electronic': {'Disco', 'Disco Polo', 'Euro-Disco', 'Italo-Disco', 'Nu-Disco'},
  },
  MapKind.synthPop: {
    'Electronic': {'Darkwave', 'Electroclash', 'New Wave', 'Synth-pop', 'Synthwave'},
  },
  MapKind.trap: {
    'Hip Hop': {'Cloud Rap', 'Crunk', 'Trap'},
  },
  MapKind.hipHop: {
    'Hip Hop': wholeGroup,
    'Electronic': {'Grime', 'Hip Hop'},
  },
  MapKind.heavyMetal: {
    'Rock': {
      'Atmospheric Black Metal',
      'Black Metal',
      'Death Metal',
      'Deathcore',
      'Depressive Black Metal',
      'Doom Metal',
      'Folk Metal',
      'Funeral Doom Metal',
      'Funk Metal',
      'Goregrind',
      'Gothic Metal',
      'Grindcore',
      'Heavy Metal',
      'Melodic Death Metal',
      'Metalcore',
      'Noisecore',
      'Nu Metal',
      'Pornogrind',
      'Post-Metal',
      'Power Metal',
      'Progressive Metal',
      'Sludge Metal',
      'Speed Metal',
      'Stoner Rock',
      'Technical Death Metal',
      'Thrash',
      'Viking Metal',
    },
  },
  MapKind.punk: {
    'Rock': {
      'Crust',
      'Emo',
      'Hardcore',
      'Melodic Hardcore',
      'Oi',
      'Pop Punk',
      'Post-Hardcore',
      'Power Violence',
      'Psychobilly',
      'Punk',
      'Ska',
    },
  },
  MapKind.indieRock: {
    'Rock': {
      'Brit Pop',
      'Dream Pop',
      'Garage Rock',
      'Indie Rock',
      'Lo-Fi',
      'Math Rock',
      'Post Rock',
      'Shoegaze',
    },
  },
  MapKind.alternativeRock: {
    'Rock': {'Alternative Rock', 'Grunge'},
  },
  MapKind.classicRock: {
    'Rock': {
      'AOR',
      'Acid Rock',
      'Arena Rock',
      'Art Rock',
      'Blues Rock',
      'Classic Rock',
      'Country Rock',
      'Folk Rock',
      'Glam',
      'Hard Rock',
      'Krautrock',
      'Prog Rock',
      'Psychedelic Rock',
      'Pub Rock',
      'Soft Rock',
      'Southern Rock',
      'Space Rock',
      'Symphonic Rock',
    },
  },
  MapKind.newWave: {
    'Rock': {'Coldwave', 'Deathrock', 'Ethereal', 'Goth Rock', 'New Wave', 'No Wave', 'Post-Punk'},
  },
  MapKind.rockAndRoll: {
    'Rock': {'Beat', 'Doo Wop', 'Mod', 'Rock & Roll', 'Rockabilly', 'Surf', 'Twist', 'Yé-Yé'},
  },
};

/// The part per kind and full style label, and per kind and style group.
final _partByStyle = <(MapKind, String), MapKind>{
  for (final MapEntry(key: part, value: groups) in stylesOfParts.entries)
    for (final MapEntry(key: group, value: styles) in groups.entries)
      for (final style in styles) (part.base, '$group$styleGroupSeparator$style'): part,
};
final _partByGroup = <(MapKind, String), MapKind>{
  for (final MapEntry(key: part, value: groups) in stylesOfParts.entries)
    for (final MapEntry(key: group, value: styles) in groups.entries)
      if (styles.isEmpty) (part.base, group): part,
};

/// The part of [kind] (one of the nine) that a song with the best style [style] can be in, whether
/// it shows or not. Null for the rest of the kind: it has no part for that style, or the song has
/// no style.
MapKind? mapPartOf(MapKind kind, String? style) {
  if (style == null) return null;
  return _partByStyle[(kind, style)] ??
      _partByGroup[(kind, style.split(styleGroupSeparator).first)];
}
