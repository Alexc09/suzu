import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_saved_keys.dart';
import 'package:music_player/data/music_map/map_walk.dart';
import 'package:music_player/data/music_map/music_map.dart';

import 'map_test_kit.dart';

MusicMap _mapWith(Iterable<MapKind> places) => MusicMap(
  songIdsByKind: {
    for (final (i, place) in places.indexed) place: [i + 1],
  },
  notYetSongIds: const [],
  mixSongIds: const [],
);

const _folk = MapKind('Folk, World, & Country');
const _rock = MapKind('Rock');
const _punk = MapKind('Rock---Punk');
const _metal = MapKind('Rock---Heavy Metal');

String _saved(List<MapKind> stops) => MapWalk([
  for (final kind in stops) MapWalkStop(kind, const [1]),
]).listKey;

void main() {
  final split = _mapWith([_folk, _rock, _punk, _metal, MapKind.other]);
  final whole = _mapWith([_folk, _rock]);

  test('a saved style is itself while it has a place, else its genre', () {
    expect(savedMapKind(_metal.name, split), _metal);
    expect(savedMapKind(_metal.name, whole), _rock);
  });

  test('a genre and "Other music" stay, also without songs; an unknown name is nothing', () {
    for (final kind in [_rock, const MapKind('Electronic'), MapKind.other]) {
      expect(savedMapKind(kind.name, split), kind);
      expect(savedMapKind(kind.name, whole), kind);
    }
    expect(savedMapKind('polkaTown', split), isNull);
    expect(savedMapKind('polkaTown---Polka', split), isNull);
    expect(savedMapKind('', split), isNull);
  });

  test('a walk over all 400 styles and all genres reads back as it was saved', () {
    final stops = {
      for (final style in allStyles) MapKind.ofStyle(style),
      for (final genre in MapKind.genres) MapKind(genre),
    }.toList();
    expect(stops, hasLength(greaterThan(400)));
    expect(savedWalkStops(_saved(stops), _mapWith(stops)), stops);
  });

  test('stops that are one place now join; unknown ones are left out', () {
    expect(savedWalkStops(_saved([_metal, _punk, _folk, _rock, _metal]), whole), [
      _rock,
      _folk,
      _rock,
    ]);
    expect(savedWalkStops(_saved([_metal, _punk]), whole), [_rock]);
    expect(savedWalkStops('${_rock.name}|polkaTown|${_rock.name}', whole), [_rock]);
    expect(savedWalkStops('', whole), isEmpty);
  });
}
