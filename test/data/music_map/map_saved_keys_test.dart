import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_saved_keys.dart';
import 'package:music_player/data/music_map/map_walk.dart';
import 'package:music_player/data/music_map/music_map.dart';

MusicMap _mapWith(List<MapKind> places) => MusicMap(
  songIdsByKind: {
    for (final (i, place) in places.indexed) place: [i + 1],
  },
  notYetSongIds: const [],
  mixSongIds: const [],
);

void main() {
  final split = _mapWith([MapKind.calmPiano, MapKind.loudRock, MapKind.punk, MapKind.heavyMetal]);
  final whole = _mapWith([MapKind.calmPiano, MapKind.loudRock]);

  test('a saved part is itself while it shows, else its kind', () {
    expect(savedMapKind('heavyMetal', split), MapKind.heavyMetal);
    expect(savedMapKind('heavyMetal', whole), MapKind.loudRock);
  });

  test('one of the nine stays itself, also without songs; an unknown name is nothing', () {
    expect(savedMapKind('loudRock', split), MapKind.loudRock);
    expect(savedMapKind('danceBeats', split), MapKind.danceBeats);
    expect(savedMapKind('polkaTown', split), isNull);
    expect(savedMapKind('', split), isNull);
  });

  test('a walk reads back as it was saved while its places show', () {
    const stops = [MapKind.heavyMetal, MapKind.calmPiano, MapKind.punk, MapKind.loudRock];
    final saved = MapWalk([
      for (final kind in stops) MapWalkStop(kind, const [1]),
    ]).listKey;
    expect(savedWalkStops(saved, split), stops);
    expect(savedWalkStops('calmPiano,jazzAndAcoustic', split), [
      MapKind.calmPiano,
      MapKind.jazzAndAcoustic,
    ]);
  });

  test('stops that are one place now join; unknown ones are left out', () {
    expect(savedWalkStops('heavyMetal,punk,calmPiano,loudRock,heavyMetal', whole), [
      MapKind.loudRock,
      MapKind.calmPiano,
      MapKind.loudRock,
    ]);
    expect(savedWalkStops('heavyMetal,punk', whole), [MapKind.loudRock]);
    expect(savedWalkStops('calmPiano,polkaTown,calmPiano', whole), [MapKind.calmPiano]);
    expect(savedWalkStops('', whole), isEmpty);
  });

  test('a key of two known places is of a walk', () {
    expect(isWalkKey('calmPiano,brightPop'), isTrue);
    for (final key in ['calmPiano', 'calmPiano,polkaTown', '', null]) {
      expect(isWalkKey(key), isFalse, reason: '$key');
    }
  });

  group('a saved walk with its songs', () {
    const map = MusicMap(
      songIdsByKind: {
        MapKind.calmPiano: [1, 2, 3, 4],
        MapKind.brightPop: [11, 12, 13],
        MapKind.loudRock: [21, 22],
        MapKind.heavyMetal: [31, 32],
      },
      notYetSongIds: [],
      mixSongIds: [],
    );
    String? read(String key, List<int> songIds) => savedWalk(
      key,
      songIds,
      map,
    )?.stops.map((stop) => '${stop.kind.name} ${stop.songIds.join(' ')}').join(', ');

    test('each song is at the stop it was saved with, also on a second visit', () {
      expect(
        read('calmPiano,brightPop,calmPiano', [1, 2, 11, 12, 3]),
        'calmPiano 1 2, brightPop 11 12, calmPiano 3',
      );
    });

    test('a song that moved on the map since does not end its stop, nor take one away', () {
      // 21 is now where the walk went next, and 99 is on the map no more.
      expect(
        read('calmPiano,loudRock,brightPop', [1, 21, 99, 2, 3, 22, 11]),
        'calmPiano 1 21 99 2 3, loudRock 22, brightPop 11',
      );
      // The middle stop's only song is now in Calm piano.
      expect(
        read('calmPiano,brightPop,calmPiano', [1, 2, 3])!.split(', ').map((s) => s.split(' ')[0]),
        ['calmPiano', 'brightPop', 'calmPiano'],
      );
    });

    test('a part that shows no more is its kind, and may join the stop beside it', () {
      expect(read('punk,loudRock,calmPiano', [21, 22, 1]), 'loudRock 21 22, calmPiano 1');
    });

    test('a place without songs now is no stop; one stop is no walk', () {
      expect(read('calmPiano,danceBeats,brightPop', [1, 2, 11]), 'calmPiano 1 2, brightPop 11');
      expect(read('calmPiano,danceBeats', [1, 2]), isNull);
      expect(read('calmPiano,brightPop', []), isNull);
    });
  });
}
