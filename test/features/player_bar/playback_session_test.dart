import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/player_bar/playback_session.dart';

void main() {
  test('the Added by you group is the run right after the current song', () {
    expect(
      addedByYouRunLength(
        queueSongIds: [9, 4, 5, 6, 4],
        currentIndex: 0,
        addedByYouSongIds: {4, 5},
      ),
      2,
    );
  });
}
