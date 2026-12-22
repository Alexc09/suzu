import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/player_bar/list_order.dart';

void main() {
  List<int> order(
    List<int> upcoming, {
    required List<int> list,
    List<int> before = const [],
    Set<int> addedToEnd = const {},
  }) => inListOrder(upcoming, listSongIds: list, before: before, addedToEndSongIds: addedToEnd);

  test('each copy goes to its own place', () {
    expect(order([1, 4, 1, 3, 2], list: [1, 2, 1, 3, 4]), [1, 2, 1, 3, 4]);
  });

  test('a copy that plays or was played uses up the first place', () {
    expect(order([4, 1, 3, 2], list: [1, 2, 1, 3, 4], before: [1]), [2, 1, 3, 4]);
    expect(order([4, 1, 2], list: [1, 2, 1, 3, 1, 4], before: [1, 3, 1]), [2, 1, 4]);
  });

  test('a song played from the list before keeps its place', () {
    expect(order([3, 1, 2], list: [1, 2, 3, 4], before: [2, 1, 4]), [1, 2, 3]);
  });

  test('a copy added to the end comes after the list when its own was played', () {
    expect(order([1, 3, 2], list: [1, 2, 3], before: [1], addedToEnd: {1}), [2, 3, 1]);
    expect(order([1, 3, 2, 1], list: [1, 2, 3], addedToEnd: {1}), [1, 2, 3, 1]);
  });

  test('songs that are not in the list, or no longer, stay after it in their order', () {
    expect(order([9, 3, 8, 2], list: [1, 2, 3], before: [1]), [2, 3, 9, 8]);
    expect(order([3, 1], list: [1, 2, 1, 3]), [1, 3]);
    expect(order([], list: [1, 2]), isEmpty);
  });
}
