import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/delete/in_list_undo.dart';

void main() {
  const listKey = 'library';

  InListUndo undoOf(List<int> before, int songId, {Object key = listKey}) => InListUndo(
    listKey: key,
    songIdsBefore: before,
    songId: songId,
    title: 'Night Bus',
    onUndo: () {},
  );

  group('inListUndoIndex', () {
    test('the strip sits right after the song that was above the deleted one', () {
      expect(inListUndoIndex(undoOf([1, 2, 3, 4], 3), listKey, [1, 2, 4]), 2);
    });

    test('the first song deleted: the strip is the first item', () {
      expect(inListUndoIndex(undoOf([1, 2, 3], 1), listKey, [2, 3]), 0);
    });

    test('the last song deleted: the strip comes after the last row', () {
      expect(inListUndoIndex(undoOf([1, 2, 3], 3), listKey, [1, 2]), 2);
    });

    test('the song above has left too: it follows the nearest one still shown', () {
      expect(inListUndoIndex(undoOf([1, 2, 3, 4], 3), listKey, [1, 4]), 1);
    });

    test('the list was re-sorted: it follows the song above wherever that is now', () {
      expect(inListUndoIndex(undoOf([1, 2, 3, 4], 3), listKey, [4, 2, 1]), 2);
    });

    test('a song listed twice above (a playlist): it follows the right copy', () {
      // Before: [5, 7, 5, 9]; the 9 goes. The song above it is the second 5, now last but one.
      expect(inListUndoIndex(undoOf([5, 7, 5, 9], 9), listKey, [5, 7, 5]), 3);
    });

    test('no strip while the deleted row is still shown (the list has not caught up)', () {
      expect(inListUndoIndex(undoOf([1, 2, 3], 2), listKey, [1, 2, 3]), isNull);
    });

    test('no strip for another list, no Undo, or a song not in the list before', () {
      expect(inListUndoIndex(undoOf([1, 2, 3], 2, key: 'album'), listKey, [1, 3]), isNull);
      expect(inListUndoIndex(null, listKey, [1, 3]), isNull);
      expect(inListUndoIndex(undoOf([1, 2, 3], 8), listKey, [1, 2, 3]), isNull);
    });
  });

  group('SongListWithStrip', () {
    late ProviderContainer container;
    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    SongListWithStrip listFor(List<int> songIds) =>
        SongListWithStrip.from(container.read(inListUndoProvider), listKey, songIds);

    test('without an Undo the items are the songs', () {
      final list = listFor([1, 2, 4]);
      expect(list.itemCount, 3);
      expect([for (var i = 0; i < list.itemCount; i++) list.isStrip(i)], [false, false, false]);
      expect([for (var i = 0; i < list.itemCount; i++) list.songIndex(i)], [0, 1, 2]);
    });

    test('with the strip: one more item, and the rows after it map one song back', () {
      container.read(inListUndoProvider.notifier).show(undoOf([1, 2, 3, 4], 3));
      final list = listFor([1, 2, 4]);
      expect(list.itemCount, 4);
      expect(
        [for (var i = 0; i < list.itemCount; i++) list.isStrip(i)],
        [false, false, true, false],
      );
      expect(list.songIndex(0), 0);
      expect(list.songIndex(1), 1);
      expect(list.songIndex(3), 2);
    });

    test('hide(only:) leaves a newer strip alone', () {
      final notifier = container.read(inListUndoProvider.notifier);
      final first = undoOf([1, 2, 3], 2);
      final second = undoOf([1, 3], 3);
      notifier.show(first);
      notifier.show(second);
      notifier.hide(only: first);
      expect(container.read(inListUndoProvider), same(second));
      notifier.hide(only: second);
      expect(container.read(inListUndoProvider), isNull);
    });
  });
}
