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
    expect(savedMapKind('Reggae---Reggae', whole), const MapKind('Reggae'));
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

  test('a walk over every place reads back as it was saved', () {
    final stops = {
      for (final style in allStyles) MapKind.ofStyle(style),
      for (final genre in MapKind.genres) MapKind(genre),
    }.toList();
    expect(stops, hasLength(allStyles.length));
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

  test('a key of two known places is of a walk', () {
    expect(isWalkKey('Classical|Pop'), isTrue);
    for (final key in ['Classical', 'Classical|polkaTown', '', null]) {
      expect(isWalkKey(key), isFalse, reason: '$key');
    }
  });

  group('a saved walk with its songs', () {
    final map = MusicMap(
      songIdsByKind: {
        const MapKind('Classical'): const [1, 2, 3, 4],
        const MapKind('Pop'): const [11, 12, 13],
        _rock: const [21, 22],
        _metal: const [31, 32],
      },
      notYetSongIds: const [],
      mixSongIds: const [],
    );
    String? read(String key, List<int> songIds) => savedWalk(
      key,
      songIds,
      map,
    )?.stops.map((stop) => '${stop.kind.name} ${stop.songIds.join(' ')}').join(', ');

    test('each song is at the stop it was saved with, also on a second visit', () {
      expect(
        read('Classical|Pop|Classical', [1, 2, 11, 12, 3]),
        'Classical 1 2, Pop 11 12, Classical 3',
      );
    });

    test('a song that moved on the map since does not end its stop, nor take one away', () {
      // 21 is now where the walk went next, and 99 is on the map no more.
      expect(
        read('Classical|Rock|Pop', [1, 21, 99, 2, 3, 22, 11]),
        'Classical 1 21 99 2 3, Rock 22, Pop 11',
      );
      // The middle stop's only song is now in Classical.
      expect(read('Classical|Pop|Classical', [1, 2, 3])!.split(', ').map((s) => s.split(' ')[0]), [
        'Classical',
        'Pop',
        'Classical',
      ]);
    });

    test('a style without a place now is its genre, and may join the stop beside it', () {
      expect(read('Rock---Punk|Rock|Classical', [21, 22, 1]), 'Rock 21 22, Classical 1');
    });

    test('a place without songs now is no stop; one stop is no walk', () {
      expect(read('Classical|Electronic|Pop', [1, 2, 11]), 'Classical 1 2, Pop 11');
      expect(read('Classical|Electronic', [1, 2]), isNull);
      expect(read('Classical|Pop', []), isNull);
    });
  });
}
