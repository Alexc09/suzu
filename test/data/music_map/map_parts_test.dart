import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_kind_rules.dart';
import 'package:music_player/data/music_map/map_parts.dart';

import 'map_test_kit.dart';

/// The styles of [group] that are in no part of [kind], without the group's name.
Set<String> _rest(MapKind kind, String group) => {
  for (final style in allStyles)
    if (style.split(styleGroupSeparator) case [final g, final label])
      if (g == group && mapPartOf(kind, style) == null) label,
};

void main() {
  test('the nine come first and are their own base, then 50 parts of them', () {
    expect(MapKind.values.take(9), MapKind.nine);
    expect(MapKind.nine.map((kind) => kind.base), MapKind.nine);
    expect(MapKind.nine.where((kind) => kind.isPart), isEmpty);
    final parts = MapKind.values.skip(9);
    expect(parts, hasLength(50));
    expect(parts.every((part) => part.isPart && MapKind.nine.contains(part.base)), isTrue);
    expect(stylesOfParts.keys, parts, reason: 'the table has each part once, in the same order');
  });

  test('every style with every kind gives a part of that kind or the rest', () {
    final stylesPerPart = <MapKind, int>{};
    for (final kind in MapKind.nine) {
      for (final style in allStyles) {
        final part = mapPartOf(kind, style);
        if (part == null) continue;
        expect((part.isPart, part.base), (true, kind), reason: '$style in ${kind.name}');
        stylesPerPart[part] = (stylesPerPart[part] ?? 0) + 1;
      }
    }
    // Counted in the list the parts were planned with.
    expect(
      {for (final MapEntry(:key, :value) in stylesPerPart.entries) key.name: value},
      {
        'musicals': 1,
        'baroque': 1,
        'opera': 1,
        'choir': 1,
        'newAge': 1,
        'chillout': 6,
        'darkAmbient': 3,
        'instrumentalRock': 91,
        'kpopBallads': 1,
        'jpopBallads': 3,
        'rockBallads': 91,
        'slowSoulAndRnb': 15,
        'latinBallads': 35,
        'blues': 12,
        'folk': 3,
        'country': 5,
        'worldMusic': 18,
        'bossaNova': 2,
        'swing': 5,
        'jazzFusion': 3,
        'jpop': 3,
        'kpop': 1,
        'indiePop': 1,
        'bollywood': 1,
        'schlager': 1,
        'soulAndRnb': 8,
        'funkAndDisco': 7,
        'reggaeton': 1,
        'brazilianMusic': 6,
        'latin': 28,
        'reggae': 11,
        'childrensSongs': 3,
        'house': 12,
        'techno': 8,
        'trance': 6,
        'drumAndBass': 4,
        'dubstepAndGarage': 4,
        'hardstyleAndHardcore': 9,
        'eurodance': 6,
        'disco': 5,
        'synthPop': 5,
        'trap': 3,
        'hipHop': 25,
        'heavyMetal': 27,
        'punk': 11,
        'indieRock': 8,
        'alternativeRock': 2,
        'classicRock': 18,
        'newWave': 7,
        'rockAndRoll': 8,
      },
    );
  });

  test('the table names only styles that exist, each once per kind', () {
    final groups = {for (final style in allStyles) style.split(styleGroupSeparator).first};
    final seen = <(MapKind, String)>{};
    for (final MapEntry(key: part, value: styles) in stylesOfParts.entries) {
      for (final MapEntry(key: group, value: labels) in styles.entries) {
        expect(groups, contains(group));
        for (final style in [
          if (labels.isEmpty)
            group
          else
            ...labels.map((label) => '$group$styleGroupSeparator$label'),
        ]) {
          if (labels.isNotEmpty) expect(allStyles, contains(style));
          expect(seen.add((part.base, style)), isTrue, reason: '$style twice in ${part.base.name}');
        }
      }
    }
  });

  test('a song of every style in the table can be in that part\'s kind', () {
    for (final kind in MapKind.nine) {
      for (final style in allStyles) {
        if (mapPartOf(kind, style) == null) continue;
        final reached = {
          for (final isSung in [true, false])
            for (final energy in [-0.3, 0.2, 0.5])
              for (final mood in [SongMood.happy, SongMood.acoustic])
                mapKindOf(
                  mapFacts(style: style, isSung: isSung, energy: energy, moods: {mood}),
                  shippedMapTuning,
                ),
        };
        expect(reached, contains(kind), reason: style);
      }
    }
  });

  test('what no part names stays in the kind', () {
    expect(_rest(MapKind.brightPop, 'Pop'), {
      'Ballad',
      'Bubblegum',
      'Chanson',
      'Europop',
      'Light Music',
      'Music Hall',
      'Novelty',
      'Parody',
      'Vocal',
    });
    expect(_rest(MapKind.loudRock, 'Rock'), {
      ...['Acoustic', 'Avantgarde', 'Experimental', 'Industrial', 'Lounge', 'Neofolk', 'Noise'],
      ...['Parody', 'Pop Rock', 'Power Pop'],
    });
    expect(mapPartOf(MapKind.softBallads, 'Pop---Ballad'), isNull);
    expect(mapPartOf(MapKind.loudRock, 'Pop---K-pop'), isNull);
    expect(allStyles.map((style) => mapPartOf(MapKind.calmPiano, style)), everyElement(isNull));
    for (final kind in MapKind.nine) {
      expect(mapPartOf(kind, null), isNull);
      expect(mapPartOf(kind, 'A style this app does not know'), isNull);
      expect(mapPartOf(kind, 'Pop---A style this app does not know'), isNull);
    }
  });

  test('one style is in different parts of different kinds', () {
    expect(mapPartOf(MapKind.softBallads, 'Pop---K-pop'), MapKind.kpopBallads);
    expect(mapPartOf(MapKind.brightPop, 'Pop---K-pop'), MapKind.kpop);
    expect(mapPartOf(MapKind.jazzAndAcoustic, 'Latin---Bossanova'), MapKind.bossaNova);
    expect(mapPartOf(MapKind.brightPop, 'Latin---Bossanova'), MapKind.brazilianMusic);
    expect(mapPartOf(MapKind.softBallads, 'Latin---Bossanova'), MapKind.latinBallads);
    expect(mapPartOf(MapKind.danceBeats, 'Hip Hop---Trap'), MapKind.trap);
    expect(mapPartOf(MapKind.danceBeats, 'Hip Hop---Boom Bap'), MapKind.hipHop);
  });
}
