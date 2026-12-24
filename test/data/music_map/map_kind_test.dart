import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_walk.dart';
import 'package:music_player/data/music_map/music_map.dart';

import 'map_test_kit.dart';

void main() {
  test('a style, a genre and "Other music"', () {
    const jpop = MapKind('Pop---J-pop');
    const pop = MapKind('Pop');
    expect((jpop.isStyle, jpop.genre, jpop.base, jpop.name), (true, 'Pop', pop, 'Pop---J-pop'));
    expect((pop.isStyle, pop.genre, pop.base), (false, 'Pop', pop));
    expect((MapKind.other.isStyle, MapKind.other.base), (false, MapKind.other));
    expect(MapKind(['Pop', 'J-pop'].join('---')), jpop);
  });

  test('the genres are those of all 400 styles, but not Non-Music', () {
    final genres = {for (final style in allStyles) MapKind(style).genre};
    expect(genres..remove('Non-Music'), MapKind.genres.toSet());
    expect(MapKind.genres, isNot(contains(MapKind.other.tag)));
  });

  test('a style named as its genre is the genre, every other one its own neighbourhood; '
      'no style and Non-Music are "Other music"', () {
    const namedAsGenre = {'Classical---Classical', 'Reggae---Reggae'};
    for (final style in allStyles) {
      final kind = MapKind.ofStyle(style);
      expect(kind, switch (style) {
        _ when style.startsWith('Non-Music---') => MapKind.other,
        _ when namedAsGenre.contains(style) => MapKind(style).base,
        _ => MapKind(style),
      });
      expect(kind.isKnown, isTrue);
    }
    expect(MapKind.ofStyle(null), MapKind.other);
  });

  test('only a style with another name than its genre can be a part', () {
    expect(const MapKind('Electronic---Latin').canBePart, isTrue);
    expect(const MapKind('Latin---Latin').canBePart, isFalse);
    expect(const MapKind('Latin').canBePart, isFalse);
    expect(MapKind.other.canBePart, isFalse);
  });

  test('unknown names', () {
    for (final name in ['', 'polkaTown', 'polkaTown---Polka', 'Non-Music---Poetry']) {
      expect(MapKind(name).isKnown, isFalse, reason: name);
    }
  });

  test('the separator of a walk is in no saved name', () {
    final names = [MapKind.other.name, ...MapKind.genres, ...allStyles];
    expect(names.where((name) => name.contains(MapWalk.keySeparator)), isEmpty);
  });

  group('the style that places a song, after a style fix', () {
    const fixed = {LabelField.style};

    test("is the AI's best guess while the song still has it", () {
      final song = mapFacts(
        style: 'Rock---Punk',
        styles: {'Classical---Baroque', 'Rock---Punk'},
        fixedFields: fixed,
      );
      expect(mapStyleOf(song), 'Rock---Punk');
    });

    test('else the first style by name', () {
      final song = mapFacts(
        style: 'Rock---Punk',
        styles: {'Pop---J-pop', 'Jazz---Fusion'},
        fixedFields: fixed,
      );
      expect(mapStyleOf(song), 'Jazz---Fusion');
    });

    test('is none after "don\'t tag"', () {
      expect(mapStyleOf(mapFacts(style: 'Rock---Punk', styles: {}, fixedFields: fixed)), isNull);
    });

    test('without a fix the shown styles do not matter', () {
      expect(mapStyleOf(mapFacts(style: 'Rock---Punk', styles: {})), 'Rock---Punk');
    });
  });
}
