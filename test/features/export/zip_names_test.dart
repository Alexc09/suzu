import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/export/export_sources.dart';
import 'package:music_player/features/export/m3u8_builder.dart';
import 'package:music_player/features/export/zip_export_view_model.dart';
import 'package:music_player/features/export/zip_names.dart';

void main() {
  String safe(String name) => safeNameInZip(name, fallbackName: 'Playlist');

  test('names can hold nothing that a computer refuses or that leads out of the folder', () {
    expect(safe('A: "b"? <c>|*.mp3'), 'A b c.mp3');
    expect(safe(r'..\..\evil.mp3'), '.. .. evil.mp3');
    expect(safe('..'), 'Playlist');
    expect(safe('a\u0000\nb.mp3'), 'a b.mp3');
    expect(safe('end. .mp3'), 'end.mp3');
    expect(safe('???.mp3'), 'Playlist.mp3');
    expect(safe('.mp3'), 'Playlist.mp3');
    expect(safe('CON.mp3'), '_CON.mp3');
    expect(safe('Contact.mp3'), 'Contact.mp3');
    expect(safe('曲名 ✨.flac'), '曲名 ✨.flac');
  });

  test('a long name is cut between characters and keeps its ending', () {
    final name = safe('${'曲' * 200}.mp3');
    expect(utf8.encode(name).length, lessThanOrEqualTo(240));
    expect(name, matches(RegExp(r'^曲+\.mp3$')));
  });

  test('equal names get a number, also when only the case differs', () {
    expect(
      songNamesInZip(
        ['/a/01.mp3', '/b/01.MP3', '/c/01 (2).mp3', '/d/01.mp3', '/e/List.m3u8'],
        taken: 'List.m3u8',
        fallbackName: 'Playlist',
      ),
      ['01.mp3', '01 (2).MP3', '01 (2) (2).mp3', '01 (3).mp3', 'List (2).m3u8'],
    );
  });

  test('the playlist points to the files next to it; unreadable songs are left out', () {
    ExportSong song(int id, String path, {String title = 'T'}) => ExportSong(
      title: title,
      artist: 'A',
      durationMs: 2000,
      absolutePath: path,
      mediaStoreId: id,
    );
    final contents = ZipContents.of(
      ExportList(
        name: 'My list',
        songs: [
          song(1, '/m/x/1.mp3', title: 'One\n/etc/passwd'),
          song(2, '/m/y/1.mp3'),
          song(3, '/m/gone.mp3'),
          song(4, '/m/#4.mp3'),
          song(1, '/m/x/1.mp3'),
        ],
      ),
      sizes: {1: 10, 2: 20, 3: null, 4: 30},
      fallbackName: 'Playlist',
    );
    expect(contents.zipName, 'My list.zip');
    expect(contents.playlistFileName, 'My list.m3u8');
    expect(contents.playlistText.split('\n'), [
      '#EXTM3U',
      '#EXTINF:2,A - One /etc/passwd',
      '1.mp3',
      '#EXTINF:2,A - T',
      '1 (2).mp3',
      '#EXTINF:2,A - T',
      './#4.mp3',
      '#EXTINF:2,A - T',
      '1.mp3',
      '',
    ]);
    expect([for (final s in contents.songs) s.mediaStoreId], [1, 2, 4]);
    expect(contents.songBytes, 60);
    expect(contents.leftOutCount, 1);
    expect(contents.fileCount, 4);
  });
}
