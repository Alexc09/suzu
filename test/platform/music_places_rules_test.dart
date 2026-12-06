import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/music_folder_rules.dart';

void main() {
  group('isInMusicPlaces', () {
    test('a folder inside a place counts, one outside does not', () {
      expect(isInMusicPlaces('Podcasts/Show/', ['Podcasts/']), isTrue);
      expect(isInMusicPlaces('Audiobooks/', ['Podcasts/']), isFalse);
    });

    test('the place itself counts, with or without a trailing slash', () {
      expect(isInMusicPlaces('Podcasts/', ['Podcasts/']), isTrue);
      expect(isInMusicPlaces('Podcasts', ['Podcasts']), isTrue);
    });

    test('case does not matter', () {
      expect(isInMusicPlaces('music/K-Pop/', defaultMusicPlaces), isTrue);
      expect(isInMusicPlaces('DOWNLOAD/', defaultMusicPlaces), isTrue);
      expect(isInMusicPlaces('Podcasts/A/', ['podcasts/']), isTrue);
    });

    test('a place name is not a prefix of a longer folder name', () {
      expect(isInMusicPlaces('Music Videos/', defaultMusicPlaces), isFalse);
      expect(isInMusicPlaces('Downloads/', defaultMusicPlaces), isFalse);
    });

    test('a nested place holds only its own subtree', () {
      expect(isInMusicPlaces('Audio/Old CDs/Jazz/', ['Audio/Old CDs/']), isTrue);
      expect(isInMusicPlaces('Audio/New/', ['Audio/Old CDs/']), isFalse);
    });

    test('an empty place matches nothing', () {
      expect(isInMusicPlaces('Music/', ['']), isFalse);
      expect(isInMusicPlaces('Music/', const []), isFalse);
    });
  });

  test('topFolderOf gives the first folder, or null at the storage root', () {
    expect(topFolderOf('Podcasts/Show/'), 'Podcasts/');
    expect(topFolderOf('Podcasts'), 'Podcasts/');
    expect(topFolderOf(''), isNull);
  });
}
