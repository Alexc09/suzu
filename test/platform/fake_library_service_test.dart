import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/models.dart';

import 'platform_test_kit.dart';

void main() {
  const root = '/storage/emulated/0';
  final kpop = songRecord(1, 'Music/K-Pop/', 'a.mp3');
  final kpopLive = songRecord(2, 'Music/K-Pop/Live/', 'b.mp3');
  final remixes = songRecord(3, 'Music/K-Pop Remixes/', 'c.mp3');
  final kpopSecond = songRecord(4, 'Music/K-Pop/', 'd.mp3');

  FakeLibraryService library({bool granted = true}) => FakeLibraryService(
    songs: [kpop, kpopLive, remixes, kpopSecond],
    artworkByMediaStoreId: {
      1: Uint8List.fromList([1, 2, 3]),
    },
    isPermissionGranted: granted,
  );

  test('library calls throw until the permission is granted', () async {
    final service = library(granted: false);
    expect(await service.hasAudioPermission(), isFalse);
    expect(
      service.listMusicFolders(),
      throwsA(isA<AudioPermissionDeniedException>()),
    );
    expect(await service.requestAudioPermission(), isTrue);
    expect(service.permissionRequestCount, 1);
    expect(await service.listMusicFolders(), hasLength(3));
  });

  test('a refused permission stays refused', () async {
    final service = library(granted: false)..grantsPermissionOnRequest = false;
    expect(await service.requestAudioPermission(), isFalse);
    expect(await service.hasAudioPermission(), isFalse);
  });

  test('folders count songs directly inside, sorted by path', () async {
    final folders = await library().listMusicFolders();
    expect(folders, [
      const MusicFolder(
        path: '$root/Music/K-Pop',
        relativePath: 'Music/K-Pop/',
        songCount: 2,
      ),
      const MusicFolder(
        path: '$root/Music/K-Pop Remixes',
        relativePath: 'Music/K-Pop Remixes/',
        songCount: 1,
      ),
      const MusicFolder(
        path: '$root/Music/K-Pop/Live',
        relativePath: 'Music/K-Pop/Live/',
        songCount: 1,
      ),
    ]);
  });

  test(
    'scan includes subfolders but not folders with the same prefix',
    () async {
      final songs = await library().scanSongs(['$root/Music/K-Pop']);
      expect(songs.map((s) => s.mediaStoreId), [1, 2, 4]);
    },
  );

  test('scan with no picked folders finds nothing', () async {
    expect(await library().scanSongs([]), isEmpty);
  });

  test('artwork comes back only for songs with a cover', () async {
    final service = library();
    expect(await service.loadArtwork(1, 300), [1, 2, 3]);
    expect(await service.loadArtwork(2, 300), isNull);
  });

  test('queue item from a song points at its MediaStore URI', () {
    final item = QueueItem.fromSong(songId: 7, song: kpop);
    expect(item.uri, 'content://media/external/audio/media/1');
    expect(item.songId, 7);
    expect(item.durationMs, kpop.durationMs);
  });
}
