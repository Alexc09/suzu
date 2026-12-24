import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/car/car_library_snapshot.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/queries/library_song.dart';

/// The snapshot the Kotlin tests read (car/CarTestKit.kt): both sides must agree on it.
const _sharedFixture = 'android/app/src/test/resources/car/snapshot_v1.json';

LibrarySong _song(
  int id,
  String title,
  String artist,
  String album,
  String folder,
  int durationMs, {
  int? trackNumber,
}) => LibrarySong(
  id: id,
  mediaStoreId: 100 + id,
  title: title,
  artist: artist,
  album: album,
  relativePath: folder,
  durationMs: durationMs,
  dateAddedSec: 0,
  trackNumber: trackNumber,
);

/// Made-up songs, never the owner's library.
final _songs = [
  _song(
    1,
    'Paper Lanterns',
    'Mira Vale',
    'Night Market',
    'Music/Anime/OST/',
    200000,
    trackNumber: 1,
  ),
  _song(2, 'Ember Road', 'Mira Vale', 'Night Market', 'Music/Anime/OST/', 180000, trackNumber: 2),
  _song(3, 'Glass Harbour', 'The Quiet Hours', 'Hymns', 'Music/', 240000),
  _song(4, 'Café Noir', ' ', '', 'Music/', 150000),
  _song(5, 'ほたる', 'Aoi', 'Natsu', 'Music/Anime/OST/', 210000),
];

CarSnapshotInputs _inputs({
  bool isAiOn = true,
  List<LibrarySong>? songs,
  List<CarPlaylistInput> smartPlaylists = const [
    CarPlaylistInput(id: 4, name: 'Calm evenings', songIds: [5, 3]),
  ],
}) => CarSnapshotInputs(
  songs: songs ?? _songs,
  recentSongIds: const [3, 1],
  favouriteSongIds: const [2],
  playlists: const [
    CarPlaylistInput(id: 9, name: 'Road trip', songIds: [2, 3, 2, 1]),
  ],
  smartPlaylists: smartPlaylists,
  mixes: const [
    CarMixInput(
      mixIndex: 6,
      name: 'Calm',
      title: 'Calm · Glass Harbour, Ember Road & more',
      songIds: [3, 2],
    ),
  ],
  isAiOn: isAiOn,
  playRule: const PlayTuning(),
  recentLimit: 50,
  songFiles: const {
    1: (path: 'Music/Anime/OST/lanterns.mp3', modifiedSec: 1700000001),
    2: (path: 'Music/Anime/OST/ember.mp3', modifiedSec: 1700000002),
    3: (path: 'Music/harbour.flac', modifiedSec: 1700000003),
    4: (path: 'Music/cafe.mp3', modifiedSec: 1700000004),
    5: (path: 'Music/Anime/OST/hotaru.mp3', modifiedSec: 1700000005),
  },
);

Map<String, Object?> _snapshot(CarSnapshotInputs inputs) =>
    jsonDecode(buildCarSnapshotJson(inputs)) as Map<String, Object?>;

void main() {
  test('a "no artist" tag goes as no artist, so the car shows "Unknown artist" (R2-F09)', () {
    final songs = [
      _song(1, 'Paper Lanterns', 'Unknown Artist', '', 'Music/', 200000),
      _song(2, 'Ember Road', '<unknown>', '', 'Music/', 180000),
    ];
    final snapshot = _snapshot(_inputs(songs: songs));
    final sent = [for (final song in snapshot['songs']! as List) (song as Map)['artist']];
    expect(sent, ['', '']);
  });

  test('builds the same snapshot the Kotlin side is tested with', () {
    final expected = jsonDecode(File(_sharedFixture).readAsStringSync());

    expect(_snapshot(_inputs()), expected);
  });

  // The car's search lists the songs it finds in the order they are sent.
  test('songs go album by album, in track order, disc by disc; songs without an album last', () {
    final songs = [
      _song(1, 'Amber', 'Mira Vale', '', 'Music/', 1000, trackNumber: 1),
      _song(2, 'Birch', 'Mira Vale', 'Night Market', 'Music/', 1000, trackNumber: 2001),
      _song(3, 'Cedar', 'Mira Vale', 'Night Market', 'Music/', 1000),
      _song(4, 'Dune', 'Mira Vale', 'Night Market', 'Music/', 1000, trackNumber: 1002),
      _song(5, 'Ember', 'Mira Vale', 'Hymns', 'Music/', 1000, trackNumber: 7),
      _song(6, 'Fable', 'Mira Vale', 'Night Market', 'Music/', 1000, trackNumber: 1001),
    ];
    final snapshot = _snapshot(_inputs(songs: songs));

    expect([for (final s in snapshot['songs']! as List) (s as Map)['id']], [5, 6, 4, 2, 3, 1]);
  });

  test('folders with the most songs come first, artists with no name last', () {
    final snapshot = _snapshot(_inputs());

    expect([for (final f in snapshot['folders']! as List) (f as Map)['path']], ['Anime/OST', '']);
    expect(
      [for (final a in snapshot['artists']! as List) (a as Map)['name']],
      ['Mira Vale', 'Aoi', 'The Quiet Hours', ''],
    );
  });

  test('with AI off the car gets no mixes, but the smart playlists given to it', () {
    final snapshot = _snapshot(_inputs(isAiOn: false));

    expect(snapshot['mixes'], isEmpty);
    expect(snapshot['smartPlaylists'], hasLength(1));
  });

  test('a smart playlist whose songs are not known now goes without a list', () {
    final snapshot = _snapshot(
      _inputs(smartPlaylists: const [CarPlaylistInput(id: 4, name: 'Axis', songIds: null)]),
    );
    expect(snapshot['smartPlaylists'], [
      {'id': 4, 'name': 'Axis'},
    ]);
  });

  test('lists name only songs that are still in the library', () {
    final snapshot = _snapshot(_inputs(songs: _songs.where((s) => s.id != 2).toList()));

    expect((snapshot['playlists']! as List).single, containsPair('songIds', [3, 1]));
    expect(snapshot['favouriteSongIds'], isEmpty);
    expect((snapshot['mixes']! as List).single, containsPair('songIds', [3]));
    expect((snapshot['smartPlaylists']! as List).single, containsPair('songIds', [5, 3]));
  });
}
