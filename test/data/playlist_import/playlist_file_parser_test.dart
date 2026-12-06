import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/playlist_import/playlist_file_parser.dart';

void main() {
  group('parsePlaylistText', () {
    test('keeps song lines in order with their #EXTINF length and title', () {
      const text =
          '#EXTM3U\n'
          '#EXTINF:213,Made-Up Band - Paper Lanterns\n'
          '/storage/emulated/0/Music/Test/Paper Lanterns.mp3\n'
          '\n'
          '# a comment\n'
          '#EXTINF:-1,Glass River\n'
          '../Test/Glass River.flac\n'
          'Sunday Static.ogg\n';
      expect(parsePlaylistText(text), const [
        PlaylistFileEntry(
          location: '/storage/emulated/0/Music/Test/Paper Lanterns.mp3',
          displayName: 'Made-Up Band - Paper Lanterns',
          durationSeconds: 213,
        ),
        PlaylistFileEntry(location: '../Test/Glass River.flac', displayName: 'Glass River'),
        PlaylistFileEntry(location: 'Sunday Static.ogg', displayName: 'Sunday Static'),
      ]);
    });

    test(r'handles \r\n and \r line ends, a byte order mark and outer spaces', () {
      const text = '\uFEFF#EXTM3U\r\n#EXTINF:90,One\r\n  a\\One.mp3  \rTwo.mp3\r\n';
      expect(parsePlaylistText(text), const [
        PlaylistFileEntry(location: r'a\One.mp3', displayName: 'One', durationSeconds: 90),
        PlaylistFileEntry(location: 'Two.mp3', displayName: 'Two'),
      ]);
    });

    test('#EXTINF with attributes, decimals and lower case', () {
      const text = '#extinf:12.6 tvg-id="x",Title\nx.mp3\n#EXTINF:abc\ny.mp3';
      expect(parsePlaylistText(text), const [
        PlaylistFileEntry(location: 'x.mp3', displayName: 'Title', durationSeconds: 13),
        PlaylistFileEntry(location: 'y.mp3', displayName: 'y'),
      ]);
    });

    test('an #EXTINF describes only the next song line', () {
      const text = '#EXTINF:100,First\na.mp3\nb.mp3';
      expect(
        parsePlaylistText(text)[1],
        const PlaylistFileEntry(location: 'b.mp3', displayName: 'b'),
      );
    });

    test('a file with no song lines gives nothing', () {
      expect(parsePlaylistText(''), isEmpty);
      expect(parsePlaylistText('#EXTM3U\n#EXTINF:10,Only a tag\n\n'), isEmpty);
    });
  });

  group('playlistLocationOf', () {
    test('absolute Android path', () {
      final location = playlistLocationOf('/storage/emulated/0/Music/Test/a.mp3')!;
      expect(location.isAbsolute, isTrue);
      expect(location.absolutePath, '/storage/emulated/0/Music/Test/a.mp3');
    });

    test('file:// URIs are percent-decoded', () {
      final location = playlistLocationOf(
        'file:///storage/emulated/0/Music/My%20Songs/caf%C3%A9.mp3',
      )!;
      expect(location.isAbsolute, isTrue);
      expect(location.segments, ['storage', 'emulated', '0', 'Music', 'My Songs', 'café.mp3']);
      expect(playlistLocationOf('FILE://localhost/a/b.mp3')!.absolutePath, '/a/b.mp3');
    });

    test('a bad escape in a file:// URI keeps the text as written', () {
      expect(playlistLocationOf('file:///a/100%.mp3')!.segments, ['a', '100%.mp3']);
    });

    test(r'Windows backslashes, drive letters, . and .. segments', () {
      expect(playlistLocationOf(r'..\Music\Test\a.mp3')!.segments, ['Music', 'Test', 'a.mp3']);
      expect(playlistLocationOf(r'C:\Users\x\Music\a.mp3')!.segments, [
        'C:',
        'Users',
        'x',
        'Music',
        'a.mp3',
      ]);
      expect(playlistLocationOf('./Test/../Other/./a.mp3')!.segments, ['Other', 'a.mp3']);
      expect(playlistLocationOf('../../a.mp3')!.isAbsolute, isFalse);
    });

    test('http and other URLs are not files on this phone', () {
      expect(playlistLocationOf('https://example.com/stream.mp3'), isNull);
      expect(playlistLocationOf('content://media/external/audio/media/5'), isNull);
    });
  });
}
