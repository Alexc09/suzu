import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/queue/song_copies.dart';
import 'package:music_player/features/player_bar/list_order.dart';

void main() {
  /// A queue with song [playing] after [heard]; [toEnd] are the songs of [upcoming] that the user
  /// added to the end.
  QueueSections queue({
    List<int> heard = const [],
    required int playing,
    List<int> next = const [],
    List<int> upcoming = const [],
    Set<int> toEnd = const {},
  }) {
    // Of two copies the last is the one added.
    final added = {for (final id in toEnd) upcoming.lastIndexOf(id)};
    QueuePlace place(int id, {bool isPlayNext = false, bool isAddedToEnd = false}) =>
        (songId: id, isPlayNext: isPlayNext, isAddedToEnd: isAddedToEnd);
    return QueueSections.of(
      [
        ...heard.map(place),
        place(playing),
        for (final id in next) place(id, isPlayNext: true),
        for (final (index, id) in upcoming.indexed) place(id, isAddedToEnd: added.contains(index)),
      ],
      currentIndex: heard.length,
      nextCount: next.length,
    );
  }

  /// The songs before the one that plays, and the ones to come.
  List<List<int>> idsOf(SongsAround around) => [
    [for (final place in around.before) place.songId],
    [for (final place in around.upcoming) place.songId],
  ];

  group('shuffle on: what is mixed', () {
    List<List<int>> mix(QueueSections queue, List<int> list) => idsOf(wholeListToMix(queue, list));

    test('every other song of the list, also the ones before the song that plays', () {
      expect(mix(queue(heard: [1, 2, 3], playing: 4, upcoming: [5]), [1, 2, 3, 4, 5]), [
        <int>[],
        [1, 2, 3, 5],
      ]);
    });

    test('not what the user removed', () {
      // 2 was removed after it was heard, 5 before.
      expect(mix(queue(heard: [1], playing: 3, upcoming: [4]), [1, 2, 3, 4, 5]), [
        <int>[],
        [1, 4],
      ]);
    });

    test('a heard song from outside the list stays before the song that plays', () {
      expect(mix(queue(heard: [1, 9, 2], playing: 3, upcoming: [4]), [1, 2, 3, 4]), [
        [9],
        [1, 2, 4],
      ]);
      expect(mix(queue(heard: [9, 1, 9, 2], playing: 3), [1, 2, 3]), [
        [9],
        [1, 2],
      ]);
      expect(mix(queue(heard: [9, 1], playing: 9, upcoming: [2]), [1, 2]), [
        <int>[],
        [1, 2],
      ]);
    });

    test('a heard song that was put to play next again comes once', () {
      expect(mix(queue(heard: [1, 2], playing: 3, next: [1], upcoming: [4]), [1, 2, 3, 4]), [
        <int>[],
        [2, 4],
      ]);
    });

    test('the song that plays does not come again when the user added it once more', () {
      expect(mix(queue(heard: [1, 2, 3], playing: 1), [1, 2, 3]), [
        <int>[],
        [2, 3],
      ]);
    });

    test('a copy added to the end is one more than the list has', () {
      final around = wholeListToMix(queue(heard: [1], playing: 2, upcoming: [3, 1], toEnd: {1}), [
        1,
        2,
        3,
      ]);
      expect(idsOf(around), [
        <int>[],
        [1, 3, 1],
      ]);
      expect([for (final place in around.upcoming) place.isAddedToEnd], [false, false, true]);
    });

    test('a song that is in the list twice comes as often as it did not play', () {
      expect(mix(queue(heard: [1, 2], playing: 1, upcoming: [3]), [1, 2, 1, 3]), [
        <int>[],
        [1, 2, 3],
      ]);
    });

    test('without a list only the songs to come are mixed', () {
      expect(mix(queue(heard: [1, 2], playing: 3, upcoming: [4]), []), [
        [1, 2],
        [4],
      ]);
    });
  });

  group('shuffle off: the order of the list', () {
    List<List<int>> order(QueueSections queue, List<int> list) => idsOf(inListOrder(queue, list));

    test('stands around the song that plays, also after several songs were heard', () {
      expect(order(queue(heard: [5, 2], playing: 3, upcoming: [1, 4]), [1, 2, 3, 4, 5]), [
        [1, 2],
        [4, 5],
      ]);
    });

    test('each copy goes to its own place', () {
      expect(order(queue(playing: 5, upcoming: [1, 4, 1, 3, 2]), [1, 2, 1, 3, 4, 5]), [
        [1, 2, 1, 3, 4],
        <int>[],
      ]);
    });

    test('the copy that plays is the first one not heard yet', () {
      const list = [1, 2, 1, 3, 4];
      expect(order(queue(playing: 1, upcoming: [4, 1, 3, 2]), list), [
        <int>[],
        [2, 1, 3, 4],
      ]);
      expect(order(queue(heard: [1, 3], playing: 1, upcoming: [4, 2]), list), [
        [1, 2],
        [3, 4],
      ]);
    });

    test('a song from outside the list plays on from the last song of the list heard', () {
      const list = [1, 2, 3, 4];
      expect(order(queue(heard: [4, 2], playing: 9, upcoming: [3, 1]), list), [
        [1, 2],
        [3, 4],
      ]);
      expect(order(queue(heard: [8, 3, 7], playing: 9, upcoming: [4, 2, 1]), list), [
        [8, 7, 1, 2, 3],
        [4],
      ]);
      expect(order(queue(playing: 9, upcoming: [3, 1, 4, 2]), list), [<int>[], list]);
    });

    test('a song put to play next is not in its place in the list too', () {
      const list = [1, 2, 3, 4, 5];
      expect(order(queue(playing: 3, next: [5], upcoming: [4, 1, 2]), list), [
        [1, 2],
        [4],
      ]);
      expect(order(queue(heard: [4], playing: 3, next: [4], upcoming: [5, 1, 2]), list), [
        [1, 2],
        [5],
      ]);
    });

    test('songs added to the end and songs from elsewhere stay after the list', () {
      const list = [1, 2, 3];
      expect(order(queue(heard: [1], playing: 2, upcoming: [1, 9, 3], toEnd: {1}), list), [
        [1],
        [3, 1, 9],
      ]);
      expect(order(queue(playing: 1, upcoming: [9, 3, 8, 2]), list), [
        <int>[],
        [2, 3, 9, 8],
      ]);
    });

    test('songs heard from the list before are not there twice', () {
      expect(order(queue(heard: [2, 9], playing: 3, upcoming: [4, 2, 1]), [1, 2, 3, 4]), [
        [9, 1, 2],
        [4],
      ]);
    });

    test('what the user removed does not come back', () {
      expect(order(queue(playing: 4, upcoming: [3, 1]), [1, 2, 3, 4, 5]), [
        [1, 3],
        <int>[],
      ]);
    });

    test('the own copy of the song that plays does not follow right after it', () {
      // The added copy of 3 plays; the list's own did not come yet.
      expect(order(queue(heard: [2], playing: 3, upcoming: [1, 3]), [1, 2, 3]), [
        [1, 2],
        <int>[],
      ]);
    });
  });

  test('in any queue every song stays, none is doubled, and off puts back what on mixed', () {
    final random = Random(3);
    for (var round = 0; round < 3000; round++) {
      final list = [for (var i = 0; i < 1 + random.nextInt(8); i++) random.nextInt(9)];
      final copies = {for (final id in list) id: list.where((other) => other == id).length};
      List<int> some(int most) => [
        for (var i = random.nextInt(most + 1); i > 0; i--) random.nextInt(12),
      ];
      final upcoming = some(6);
      final before = queue(
        heard: some(6),
        playing: random.nextInt(12),
        next: some(2),
        upcoming: upcoming,
        toEnd: {if (upcoming.isNotEmpty) upcoming[random.nextInt(upcoming.length)]},
      );
      List<int> all(SongsAround around) => [
        ...around.before.map((place) => place.songId),
        before.playing.songId,
        ...before.next.map((place) => place.songId),
        ...around.upcoming.map((place) => place.songId),
      ];
      int count(List<int> ids, int id) => ids.where((other) => other == id).length;
      final now = all((before: before.heard, upcoming: before.upcoming));
      for (final around in [wholeListToMix(before, list), inListOrder(before, list)]) {
        final after = all(around);
        final reason = 'list $list, queue $now playing ${before.currentIndex} → $after';
        expect(after.toSet(), now.toSet(), reason: reason);
        for (final id in now.toSet()) {
          expect(count(after, id), lessThanOrEqualTo(count(now, id)), reason: reason);
          expect(
            count(after, id),
            greaterThanOrEqualTo(min(count(now, id), copies[id] ?? 1)),
            reason: reason,
          );
        }
      }
    }
  });
}
