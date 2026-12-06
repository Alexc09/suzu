import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/format/artist_name.dart';

void main() {
  test('blank and "no artist" tags show as Unknown artist; real names stay', () {
    for (final tag in [null, '', '  ', 'Unknown Artist', 'unknown artist ', '<unknown>']) {
      expect(shownArtist(tag, 'Unknown artist'), 'Unknown artist', reason: '"$tag"');
    }
    expect(shownArtist('Made-up Band', 'Unknown artist'), 'Made-up Band');
  });
}
