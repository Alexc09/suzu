import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/queue/song_copies.dart';

void main() {
  int runLength(List<int> queue, Set<SongCopy> copies) =>
      addedByYouRunLength(queueSongIds: queue, currentIndex: 0, playNextCopies: copies);

  test('the Added by you group is the run right after the current song', () {
    final added = {(songId: 4, copy: 0), (songId: 5, copy: 0)};
    expect(runLength([9, 4, 5, 6, 4], added), 2);
    expect(runLength([9, 4, 5, 4, 6], added), 2, reason: 'the second 4 is the own one of the list');
    expect(runLength([9, 6, 4, 5], added), 0);
  });

  test('a copy is counted from the front of the queue', () {
    const queue = [1, 2, 1, 1];
    expect([for (final copy in copiesIn(queue)) copy.copy], [0, 0, 1, 2]);
    expect([for (var i = 0; i < queue.length; i++) copyAt(queue, i)], copiesIn(queue));
  });
}
