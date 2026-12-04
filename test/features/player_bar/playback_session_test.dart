import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/player_bar/playback_session.dart';

void main() {
  test('movesToReorder turns one order into the other', () {
    final current = [1, 2, 3, 4, 5];
    final target = [4, 1, 5, 3, 2];
    final working = [0, ...current];
    for (final (from, to) in movesToReorder(current, target, 1)) {
      working.insert(to, working.removeAt(from));
    }
    expect(working, [0, ...target]);
  });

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
