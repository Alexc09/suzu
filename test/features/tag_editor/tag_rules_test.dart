import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/tag_editor/tag_rules.dart';

void main() {
  group('artist split', () {
    test('splits on the design separators and feat./ft./featuring', () {
      expect(splitArtistNames('Alpha, Beta'), ['Alpha', 'Beta']);
      expect(splitArtistNames('Alpha & Beta / Gamma'), ['Alpha', 'Beta', 'Gamma']);
      expect(splitArtistNames('Alpha;Beta'), ['Alpha', 'Beta']);
      expect(splitArtistNames('Alpha × Beta'), ['Alpha', 'Beta']);
      expect(splitArtistNames('Alpha、Beta'), ['Alpha', 'Beta']);
      expect(splitArtistNames('Alpha ＆ Beta'), ['Alpha', 'Beta']);
      expect(splitArtistNames('Alpha feat. Beta'), ['Alpha', 'Beta']);
      expect(splitArtistNames('Alpha ft Beta'), ['Alpha', 'Beta']);
      expect(splitArtistNames('Alpha Featuring Beta'), ['Alpha', 'Beta']);
    });

    test('one name, a name with "feat" inside a word, and empty parts give no split', () {
      expect(splitArtistNames('Alpha'), isNull);
      expect(splitArtistNames('Softer Beta'), isNull);
      expect(splitArtistNames('Alpha,'), isNull);
      expect(splitArtistNames(''), isNull);
    });
  });

  test('genre split uses the artist separators without feat.', () {
    expect(splitGenreNames('Rock/Pop'), ['Rock', 'Pop']);
    expect(splitGenreNames('Rock feat. Pop'), isNull);
    expect(splitGenreNames('Jazz'), isNull);
  });

  test('title clean-up finds video-site junk and leaves the rest', () {
    expect(titleCleanup('Made Up Song (Official Video)'), (
      junk: '(Official Video)',
      cleanTitle: 'Made Up Song',
    ));
    expect(titleCleanup('Made Up [Lyrics] Song'), (junk: '[Lyrics]', cleanTitle: 'Made Up Song'));
    expect(titleCleanup('Song (Official Music Video)')?.cleanTitle, 'Song');
    expect(titleCleanup('Song (M/V)')?.junk, '(M/V)');
    expect(titleCleanup('Song (Live)'), isNull);
  });

  test('a year is empty or 4 digits from 1000 to next year by the clock', () {
    final now = DateTime(2026, 12, 6);
    expect(isAcceptedYear('', now), isTrue);
    expect(isAcceptedYear('1000', now), isTrue);
    expect(isAcceptedYear('2027', now), isTrue);
    expect(isAcceptedYear('2028', now), isFalse);
    expect(isAcceptedYear('0999', now), isFalse);
    expect(isAcceptedYear('201', now), isFalse);
    expect(isAcceptedYear('20a6', now), isFalse);
  });

  test('a track number is empty, 3 or 3/12, not 0 and not more than there are', () {
    for (final ok in ['', '3', '03', '3/12', '12/12', ' 3 ']) {
      expect(isAcceptedTrackNumber(ok), isTrue, reason: ok);
    }
    for (final bad in ['3/', '/12', 'A1', '3 of 12', '3/12/1', '0', '0/12', '13/12', '12345']) {
      expect(isAcceptedTrackNumber(bad), isFalse, reason: bad);
    }
  });
}
