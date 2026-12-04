import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/export/m3u8_builder.dart';

const _song1 = ExportSong(
  title: 'Paper Lanterns',
  artist: 'Made-Up Band',
  durationMs: 196400,
  absolutePath: '/storage/emulated/0/Music/Test/paper.mp3',
);
const _song2 = ExportSong(
  title: '夜の散歩',
  artist: '',
  durationMs: 61500,
  absolutePath: '/storage/emulated/0/Download/walk.flac',
);
const _sdCardSong = ExportSong(
  title: 'Far Away',
  artist: 'Nobody Real',
  durationMs: 1000,
  absolutePath: '/storage/1A2B-3C4D/Music/far.mp3',
);

void main() {
  group('exportFileName', () {
    test('adds .m3u8 and turns forbidden characters into single spaces', () {
      expect(
        exportFileName('Road trip', fallbackName: 'Playlist'),
        'Road trip.m3u8',
      );
      expect(
        exportFileName('AC/DC: best?*', fallbackName: 'Playlist'),
        'AC DC best.m3u8',
      );
    });

    test('cuts at 60 characters without splitting a character', () {
      final long = '한' * 70;
      final name = exportFileName(long, fallbackName: 'Playlist');
      expect(name, '${'한' * 60}.m3u8');
    });

    test('uses the fallback when nothing is left', () {
      expect(
        exportFileName(r'\/:*', fallbackName: 'Playlist'),
        'Playlist.m3u8',
      );
    });

    test('several playlists with the same file name get (2), (3)', () {
      expect(
        uniqueExportFileNames(['Mix', 'mix', 'Mix?'], fallbackName: 'Playlist'),
        ['Mix.m3u8', 'mix (2).m3u8', 'Mix (3).m3u8'],
      );
    });
  });

  group('song lines', () {
    test('EXTINF has rounded seconds and leaves out an unknown artist', () {
      expect(extinfLine(_song1), '#EXTINF:196,Made-Up Band - Paper Lanterns');
      expect(extinfLine(_song2), '#EXTINF:62,夜の散歩');
    });

    test('for this phone every song keeps its real path', () {
      expect(
        exportSongPath(
          _song2,
          ExportTarget.thisPhone,
          ExportFolder.musicPlaylists,
        ),
        '/storage/emulated/0/Download/walk.flac',
      );
    });

    test('for a computer paths are relative to the save folder', () {
      expect(
        exportSongPath(
          _song1,
          ExportTarget.computer,
          ExportFolder.musicPlaylists,
        ),
        '../Test/paper.mp3',
      );
      expect(
        exportSongPath(
          _song2,
          ExportTarget.computer,
          ExportFolder.musicPlaylists,
        ),
        '../../Download/walk.flac',
      );
      const music = ExportFolder(
        label: 'Music',
        storageRoot: primaryStorageRoot,
        relativePath: 'Music',
      );
      expect(
        exportSongPath(_song1, ExportTarget.computer, music),
        'Test/paper.mp3',
      );
    });

    test('for a computer a song on another volume keeps its real path', () {
      expect(
        exportSongPath(
          _sdCardSong,
          ExportTarget.computer,
          ExportFolder.musicPlaylists,
        ),
        '/storage/1A2B-3C4D/Music/far.mp3',
      );
    });

    test(
      'for a computer a folder without a file path falls back to real paths',
      () {
        const cloud = ExportFolder(
          label: 'Drive',
          platformUri: 'content://drive/tree/x',
        );
        expect(
          exportSongPath(_song1, ExportTarget.computer, cloud),
          '/storage/emulated/0/Music/Test/paper.mp3',
        );
      },
    );
  });

  test('buildM3u8 writes the header and two lines per song', () {
    expect(
      buildM3u8(
        [_song1, _song2],
        ExportTarget.thisPhone,
        ExportFolder.musicPlaylists,
      ),
      '#EXTM3U\n'
      '#EXTINF:196,Made-Up Band - Paper Lanterns\n'
      '/storage/emulated/0/Music/Test/paper.mp3\n'
      '#EXTINF:62,夜の散歩\n'
      '/storage/emulated/0/Download/walk.flac\n',
    );
  });

  test('the preview shows the header and the first two songs only', () {
    final lines = previewLines(
      [_song1, _song2, _sdCardSong],
      ExportTarget.thisPhone,
      ExportFolder.musicPlaylists,
    );
    expect(lines, hasLength(1 + 2 * previewSongCount));
    expect(lines.join('\n'), isNot(contains('Far Away')));
  });
}
