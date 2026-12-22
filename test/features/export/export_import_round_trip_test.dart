import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/playlist_import/playlist_file_parser.dart';
import 'package:music_player/data/playlist_import/playlist_song_matcher.dart';
import 'package:music_player/features/export/m3u8_builder.dart';

/// A list saved "For a computer" into Music, read by the app's own import.
void main() {
  const folder = ExportFolder(
    label: 'Music',
    storageRoot: primaryStorageRoot,
    relativePath: 'Music',
  );

  ImportableSong song(int id, String place) {
    final slash = place.lastIndexOf('/') + 1;
    return ImportableSong(
      songId: id,
      path: '$primaryStorageRoot/$place',
      relativePath: place.substring(0, slash),
      fileName: place.substring(slash),
      durationMs: 200000,
    );
  }

  List<int> roundTrip(List<ImportableSong> exported, List<ImportableSong> library) {
    final text = buildM3u8(
      [
        for (final song in exported)
          ExportSong(title: 'T', artist: 'A', durationMs: song.durationMs, absolutePath: song.path),
      ],
      ExportTarget.computer,
      folder,
    );
    return matchPlaylistEntries(
      parsePlaylistText(text),
      library,
      durationToleranceSeconds: 2,
    ).songIds;
  }

  for (final (name, first) in [
    ('#', '#'),
    ('a space', ' '),
    ('a byte order mark', '\uFEFF'),
    ('a dot', '.'),
    ('a dash', '-'),
  ]) {
    test('a song in a folder that starts with $name is found again', () {
      final wanted = song(1, 'Music/${first}Kpop/one.mp3');
      // The same file name elsewhere: only the folder tells them apart.
      final library = [wanted, song(2, 'Music/Rock/one.mp3')];
      expect(roundTrip([wanted, library.last], library), [1, 2]);
    });

    test('a file next to the list that starts with $name is found again', () {
      final wanted = song(1, 'Music/${first}1.mp3');
      expect(roundTrip([wanted], [wanted, song(2, 'Music/Rock/1.mp3')]), [1]);
    });
  }

  test('a folder that ends with a space is found again', () {
    final wanted = song(1, 'Music/Kpop /one.mp3');
    expect(roundTrip([wanted], [wanted, song(2, 'Music/Kpop/one.mp3')]), [1]);
  });

  test('only a path whose first character would be lost gets ./', () {
    expect(relativePathLine('#Kpop/one.mp3'), './#Kpop/one.mp3');
    expect(relativePathLine('../#Kpop/one.mp3'), '../#Kpop/one.mp3');
    expect(relativePathLine('Rock/#1.mp3'), 'Rock/#1.mp3');
  });
}
