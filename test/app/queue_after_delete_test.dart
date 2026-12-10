import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/delete/queue_after_delete.dart';

void main() {
  QueueBeforeDelete before(
    List<int> ids,
    int current,
    Set<int> deleted, {
    bool playing = true,
    bool repeatAll = false,
  }) => QueueBeforeDelete(
    songIds: ids,
    currentIndex: current,
    isPlaying: playing,
    deletedSongIds: deleted,
    isRepeatAll: repeatAll,
  );

  /// Applies [edits] to [queue] (with [current]) like the player does; returns the new queue
  /// and current index.
  (List<int>, int) apply(List<int> queue, int current, List<QueueEdit> edits) {
    var q = [...queue];
    var c = current;
    for (final edit in edits) {
      switch (edit) {
        case QueueSetAll(:final songIds, :final startIndex):
          q = [...songIds];
          c = q.isEmpty ? -1 : startIndex;
        case QueueReplaceRange(:final fromIndex, :final toIndex, :final songIds):
          expect(c >= fromIndex && c < toIndex, isFalse, reason: 'never the current song');
          q.replaceRange(fromIndex, toIndex, songIds);
          if (toIndex <= c) c += songIds.length - (toIndex - fromIndex);
      }
    }
    return (q, c);
  }

  test('songs not in the queue change nothing', () {
    expect(queueEditsForDelete(before([1, 2, 3], 1, {9})), isEmpty);
  });

  test('deleted songs after the current one go in one change; it keeps playing', () {
    final b = before([1, 2, 3, 4, 5], 1, {3, 5});
    final edits = queueEditsForDelete(b);
    expect(edits, hasLength(1));
    expect('${apply(b.songIds, 1, edits)}', '${([1, 2, 4], 1)}');
  });

  test('deleted songs on both sides: at most one change per side', () {
    final b = before([1, 2, 3, 4, 5, 6], 3, {1, 3, 6});
    final edits = queueEditsForDelete(b);
    expect(edits, hasLength(2));
    expect(edits.every((e) => e is QueueReplaceRange), isTrue);
    expect('${apply(b.songIds, 3, edits)}', '${([2, 4, 5], 1)}');
  });

  test('the playing song deleted: playback moves to the next song that stays', () {
    final b = before([1, 2, 3, 4], 1, {2, 3});
    final edits = queueEditsForDelete(b);
    final set = edits.single as QueueSetAll;
    expect(set.songIds, [1, 4]);
    expect(set.startIndex, 1, reason: 'song 4, the next one that stays');
    expect(set.playWhenReady, isTrue);
  });

  test('the last song deleted while paused: wraps to the first, still paused', () {
    final set =
        queueEditsForDelete(before([1, 2, 3], 2, {3}, playing: false)).single as QueueSetAll;
    expect('${(set.songIds, set.startIndex, set.playWhenReady)}', '${([1, 2], 0, false)}');
  });

  test(
    'the last song deleted while playing: back to the first, paused, as when the queue ends',
    () {
      final set = queueEditsForDelete(before([1, 2, 3], 2, {3})).single as QueueSetAll;
      expect('${(set.songIds, set.startIndex, set.playWhenReady)}', '${([1, 2], 0, false)}');
    },
  );

  test('the last song deleted with Repeat all: the first song plays on', () {
    final set =
        queueEditsForDelete(before([1, 2, 3], 2, {3}, repeatAll: true)).single as QueueSetAll;
    expect('${(set.songIds, set.startIndex, set.playWhenReady)}', '${([1, 2], 0, true)}');
  });

  test('Repeat all does not change a delete that has a next song', () {
    final set =
        queueEditsForDelete(before([1, 2, 3], 1, {2}, repeatAll: true)).single as QueueSetAll;
    expect('${(set.songIds, set.startIndex, set.playWhenReady)}', '${([1, 3], 1, true)}');
  });

  test('every queued song deleted: the queue is cleared', () {
    final set = queueEditsForDelete(before([1, 2], 0, {1, 2})).single as QueueSetAll;
    expect(set.songIds, isEmpty);
  });

  group('Undo', () {
    test('puts songs back on both sides; playback stays on the current song', () {
      final b = before([1, 2, 3, 4, 5, 6], 3, {1, 3, 6});
      final (now, c) = apply(b.songIds, 3, queueEditsForDelete(b));
      final undo = queueEditsForUndo(b, nowSongIds: now, nowCurrentIndex: c);
      expect('${apply(now, c, undo)}', '${([1, 2, 3, 4, 5, 6], 3)}');
    });

    test('the deleted playing song comes back in its place before the song playing now', () {
      final b = before([1, 2, 3, 4], 1, {2});
      final (now, c) = apply(b.songIds, 1, queueEditsForDelete(b));
      expect('${(now, c)}', '${([1, 3, 4], 1)}');
      final undo = queueEditsForUndo(b, nowSongIds: now, nowCurrentIndex: c);
      expect('${apply(now, c, undo)}', '${([1, 2, 3, 4], 2)}', reason: 'still on song 3');
    });

    test('works after playback moved on to a later song', () {
      final b = before([1, 2, 3, 4, 5], 0, {2, 4});
      final undo = queueEditsForUndo(b, nowSongIds: [1, 3, 5], nowCurrentIndex: 2);
      expect('${apply([1, 3, 5], 2, undo)}', '${([1, 2, 3, 4, 5], 4)}');
    });

    test('after the last song was deleted, Undo puts it back last; the first song stays on', () {
      final b = before([1, 2, 3], 2, {3});
      final (now, c) = apply(b.songIds, 2, queueEditsForDelete(b));
      expect('${(now, c)}', '${([1, 2], 0)}');
      final undo = queueEditsForUndo(b, nowSongIds: now, nowCurrentIndex: c);
      expect('${apply(now, c, undo)}', '${([1, 2, 3], 0)}');
    });

    test('a queue cleared by the delete comes back paused on the old song', () {
      final b = before([1, 2], 1, {1, 2});
      final set = queueEditsForUndo(b, nowSongIds: [], nowCurrentIndex: -1).single as QueueSetAll;
      expect('${(set.songIds, set.startIndex, set.playWhenReady)}', '${([1, 2], 1, false)}');
    });

    test('a queue changed since (another list played) is left alone', () {
      final b = before([1, 2, 3], 0, {2});
      expect(queueEditsForUndo(b, nowSongIds: [7, 8], nowCurrentIndex: 0), isEmpty);
    });
  });
}
