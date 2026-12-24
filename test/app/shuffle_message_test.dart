import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/shuffle_message.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';

void main() {
  final l10n = AppLocalizationsEn();

  String message(
    ListSource source, {
    ShuffleKind kind = ShuffleKind.random,
    int count = 6,
    String name = 'Late night',
    bool isWholeLibrary = false,
  }) => shuffleMessage(
    l10n,
    kind: kind,
    source: source,
    name: name,
    count: count,
    isWholeLibrary: isWholeLibrary,
    libraryCount: 646,
  );

  // The design's wording (tonal-queue.js sourcePhrase), one line per kind of list.
  const expected = {
    ListSource.playlist: 'Shuffling 6 songs from playlist “Late night”',
    ListSource.smartPlaylist: 'Shuffling 6 songs from smart playlist “Late night”',
    ListSource.mix: 'Shuffling 6 songs from the mix “Late night”',
    ListSource.album: 'Shuffling 6 songs from album “Late night”',
    ListSource.artist: 'Shuffling 6 songs by Late night',
    ListSource.folder: 'Shuffling 6 songs from folder “Late night”',
    ListSource.style: 'Shuffling 6 songs in the style “Late night”',
    ListSource.language: 'Shuffling 6 songs sung in Late night',
    ListSource.mood: 'Shuffling 6 songs tagged “Late night”',
    ListSource.instrument: 'Shuffling 6 songs with late night',
    ListSource.progression: 'Shuffling 6 songs with the chord progression “Late night”',
    ListSource.favourites: 'Shuffling 6 songs from Favourites',
    ListSource.search: 'Shuffling 6 songs from your search results',
    ListSource.recentlyPlayed: 'Shuffling 6 songs from Recently played',
    ListSource.mostPlayed: 'Shuffling 6 songs from Most played',
    ListSource.other: 'Shuffling 6 songs from “Late night”',
    ListSource.library: 'Shuffling 6 songs from your library',
    ListSource.mapKind: 'Shuffling 6 songs from “Late night”',
    ListSource.mapWalk: 'Shuffling 6 songs from your walk on the map',
  };

  for (final entry in expected.entries) {
    test('plain shuffle of a ${entry.key.name} list says: ${entry.value}', () {
      expect(message(entry.key), entry.value);
    });
  }

  test('every kind of list has a wording test', () {
    expect(expected.keys.toSet(), ListSource.values.toSet());
  });

  test('by similarity puts the mode first, with a dot', () {
    expect(
      message(ListSource.playlist, kind: ShuffleKind.similarity, count: 4),
      'Shuffling by similarity · 4 songs from playlist “Late night”',
    );
    expect(
      message(ListSource.other, kind: ShuffleKind.similarity, isWholeLibrary: true),
      'Shuffling by similarity · all 646 songs in your library',
    );
  });

  test('one song is "1 song", and the whole library keeps its own count', () {
    expect(message(ListSource.album, count: 1), 'Shuffling 1 song from album “Late night”');
    expect(message(ListSource.artist, count: 1), 'Shuffling 1 song by Late night');
    expect(
      message(ListSource.other, isWholeLibrary: true, count: 3),
      'Shuffling all 646 songs in your library',
    );
  });

  test('turning shuffle off says the list order is back', () {
    expect(
      message(ListSource.playlist, kind: ShuffleKind.off),
      'Shuffle off · back to the list order',
    );
  });
}
