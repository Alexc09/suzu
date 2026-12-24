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
}
