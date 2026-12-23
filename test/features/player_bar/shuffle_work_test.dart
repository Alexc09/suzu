import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/player_bar/queue_edits.dart';
import 'package:music_player/features/player_bar/shuffle_work.dart';

ShufflePart _part(List<int> songIds, {int firstIndex = 1}) =>
    ShufflePart(firstIndex: firstIndex, followsSongIds: const [9], songIds: songIds);

void main() {
  test('adjustedOrder keeps the order, drops songs that left and puts new ones last', () {
    expect(adjustedOrder([3, 1, 2], [1, 4, 3]), [3, 1, 4]);
    expect(adjustedOrder([3, 1, 3], [1, 3, 3, 1]), [3, 1, 3, 1]);
  });

  test('withAddedSongs moves one entry of each song to play next and appends the rest', () {
    expect(withAddedSongs([5, 1, 2, 1, 3], (next: [1, 8], toEnd: [7, 2]), playedCount: 1), [
      5,
      1,
      8,
      2,
      1,
      3,
      7,
      2,
    ]);
  });

  group('orderQueueAsItIs', () {
    test('a queue that changes a few times: the last order is adjusted to it', () async {
      var version = 0;
      final workedOut = <List<int>>[];
      final written = <(List<int>, List<int>)>[];
      final result = await orderQueueAsItIs(
        _part([1, 2]),
        edits: QueueEdits(),
        read: () async => _part([1, 2, if (version < 5) 10 + version++ else 14]),
        workOut: (part) async {
          workedOut.add(part.songIds);
          return part.songIds.reversed.toList();
        },
        isObsolete: () => false,
        write: (part, order) async => written.add((part.songIds, order)),
      );
      expect(workedOut, hasLength(3), reason: 'the slow work is not done for every change');
      expect(result, isTrue);
      expect(written.single.$1, [1, 2, 14]);
      expect(written.single.$2, [2, 1, 14]);
    });

    test('a queue that never stops changing ends in an error, not in a loop', () async {
      var version = 0;
      await expectLater(
        orderQueueAsItIs(
          _part([1, 2]),
          edits: QueueEdits(),
          read: () async => _part([1, 2], firstIndex: ++version + 1),
          workOut: (part) async => part.songIds,
          isObsolete: () => false,
          write: (_, _) async => fail('the order is not for this queue'),
        ),
        throwsStateError,
      );
      expect(version, 10);
    });

    test('an obsolete order is dropped', () async {
      final result = await orderQueueAsItIs(
        _part([1, 2]),
        edits: QueueEdits(),
        read: () async => fail('nothing needs the queue any more'),
        workOut: (part) async => part.songIds,
        isObsolete: () => true,
        write: (_, _) async => fail('nobody needs the order any more'),
      );
      expect(result, isFalse);
    });
  });
}
