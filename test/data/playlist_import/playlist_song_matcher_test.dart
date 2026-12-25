import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/playlist_import/playlist_file_parser.dart';
import 'package:music_player/data/playlist_import/playlist_song_matcher.dart';

/// Made-up songs on the phone's main storage.
ImportableSong song(int id, String relativePath, String fileName, {int seconds = 200}) =>
    ImportableSong(
      songId: id,
      path: '/storage/emulated/0/$relativePath$fileName',
      relativePath: relativePath,
      fileName: fileName,
      durationMs: seconds * 1000,
    );

PlaylistFileEntry line(String location, {int? seconds}) =>
    PlaylistFileEntry(location: location, displayName: location, durationSeconds: seconds);

void main() {
  final songs = [
    song(1, 'Music/Test/', 'Paper Lanterns.mp3'),
    song(2, 'Music/Test/', 'Glass River.mp3'),
    song(3, 'Music/Classic/', 'Rêves.flac'),
    // Same file name in two folders, different lengths.
    song(4, 'Music/Live/', 'Intro.mp3', seconds: 60),
    song(5, 'Music/Studio/', 'Intro.mp3', seconds: 95),
    // Same folder name and file name on two storage volumes.
    ImportableSong(
      songId: 6,
      path: '/storage/0F0F-1234/Music/Test/Twin.mp3',
      relativePath: 'Music/Test/',
      fileName: 'Twin.mp3',
      durationMs: 100000,
    ),
    song(7, 'Music/Test/', 'Twin.mp3', seconds: 150),
  ];

  List<int> found(List<PlaylistFileEntry> entries, {double tolerance = 2}) =>
      matchPlaylistEntries(entries, songs, durationToleranceSeconds: tolerance).songIds;

  test('1. an absolute path equal to a song path, in any case', () {
    expect(found([line('/STORAGE/emulated/0/music/test/paper lanterns.MP3')]), [1]);
    expect(found([line('/storage/0F0F-1234/Music/Test/Twin.mp3')]), [6]);
    expect(found([line('file:///storage/emulated/0/Music/Test/Twin.mp3')]), [7]);
  });

  test('2. a computer export, another phone and a PC path match by their trailing folders', () {
    expect(found([line('../Test/Glass River.mp3')]), [2]);
    expect(found([line('/storage/9999-0000/Music/Test/Glass River.mp3')]), [2]);
    expect(found([line(r'D:\My Music\Studio\Intro.mp3')]), [5]);
    expect(found([line('Live/Intro.mp3')]), [4]);
  });

  test('names compare without accents or Unicode composition (NFC and NFD)', () {
    const decomposed = 'Re\u0302ves.flac'; // "ê" as "e" + a combining circumflex
    expect(found([line('Classic/$decomposed')]), [3]);
    expect(found([line('/sdcard/Music/Classic/reves.flac')]), [3]);
  });

  test('two names that are alike: the one written exactly like the line', () {
    final alike = [
      song(1, 'Music/Test/', 'カ.mp3'),
      song(2, 'Music/Test/', 'ガ.mp3'),
      song(3, 'Music/Other/', 'Cafe.mp3'),
      song(4, 'Music/Other/', 'Café.mp3'),
    ];
    List<int> found(List<String> lines) => matchPlaylistEntries(
      [for (final location in lines) line(location, seconds: 200)],
      alike,
      durationToleranceSeconds: 2,
    ).songIds;
    expect(
      found([
        '/storage/emulated/0/Music/Test/ガ.mp3',
        '/storage/emulated/0/Music/Test/カ.mp3',
        '../Other/Café.mp3',
        r'D:\Other\Cafe.mp3',
        'ガ.mp3',
      ]),
      [2, 1, 4, 3, 2],
    );
    expect(found(['../Other/CAFE.mp3']), isEmpty, reason: 'could be either');
  });

  test('3. a file name alone: the one song with that name', () {
    expect(found([line('Paper Lanterns.mp3')]), [1]);
    expect(found([line('Elsewhere/Glass River.mp3')]), [2]);
  });

  test('3. several songs with that name: the #EXTINF length decides within the tolerance', () {
    expect(found([line('Intro.mp3', seconds: 94)]), [5]);
    expect(found([line('Intro.mp3', seconds: 62)]), [4]);
    expect(found([line('Intro.mp3', seconds: 63)]), isEmpty, reason: '3 s is outside 2 s');
    expect(found([line('Intro.mp3', seconds: 63)], tolerance: 3), [4]);
    expect(found([line('Intro.mp3')]), isEmpty, reason: 'no length, still ambiguous');
    expect(found([line('Intro.mp3', seconds: 78)], tolerance: 20), isEmpty, reason: 'both close');
  });

  test('a path both volumes share falls back to the length', () {
    expect(found([line('../Test/Twin.mp3', seconds: 101)]), [6]);
    expect(found([line('../Test/Twin.mp3')]), isEmpty);
  });

  test('missing songs are listed in file order; a song listed twice stays twice; order kept', () {
    final entries = [
      line('Glass River.mp3'),
      line('Not Here.mp3'),
      line('../Test/Paper Lanterns.mp3'),
      line('Glass River.mp3'),
      line('https://example.com/x.mp3'),
    ];
    final match = matchPlaylistEntries(entries, songs, durationToleranceSeconds: 2);
    expect(match.songIds, [2, 1, 2]);
    expect(match.missing, [entries[1], entries[4]]);
  });

  test('songs that are not in the list (missing files) never match', () {
    final match = matchPlaylistEntries(
      [line('Paper Lanterns.mp3')],
      const [],
      durationToleranceSeconds: 2,
    );
    expect(match.songIds, isEmpty);
  });
}
