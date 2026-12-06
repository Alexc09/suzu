import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/selection/song_selection.dart';

/// Selection mode's state (design tonal-select.js): long-press starts it in one list, taps tick.
void main() {
  late ProviderContainer container;
  SongSelection selection() => container.read(songSelectionProvider.notifier);
  SongSelectionState state() => container.read(songSelectionProvider);

  const albumList = ('album', 1);
  const playlistList = ('playlist', 2);
  const albumSongs = [10, 11, 12, 13];

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  test('a long-press starts selection in that list with that song ticked', () {
    expect(state().isActive, isFalse);
    selection().longPress(albumList, albumSongs, 12);
    expect(state().isActive, isTrue);
    expect(state().listKey, albumList);
    expect(state().listSongIds, albumSongs);
    expect(state().selectedIds, [12]);
  });

  test('a long-press in the same list toggles the song', () {
    selection().longPress(albumList, albumSongs, 12);
    selection().longPress(albumList, albumSongs, 10);
    expect(state().selectedIds, [12, 10]);
    selection().longPress(albumList, albumSongs, 12);
    expect(state().selectedIds, [10]);
  });

  test('a long-press in another list starts afresh there', () {
    selection().longPress(albumList, albumSongs, 12);
    selection().longPress(albumList, albumSongs, 13);
    selection().longPress(playlistList, const [20, 21], 21);
    expect(state().listKey, playlistList);
    expect(state().listSongIds, [20, 21]);
    expect(state().selectedIds, [21]);
  });

  test('unticking the last song leaves selection mode', () {
    selection().longPress(albumList, albumSongs, 12);
    selection().toggle(11);
    selection().toggle(12);
    expect(state().isActive, isTrue);
    selection().toggle(11);
    expect(state().isActive, isFalse);
    expect(state(), const SongSelectionState(), reason: 'no list is remembered');
  });

  test('toggle does nothing outside selection mode', () {
    selection().toggle(11);
    expect(state().isActive, isFalse);
  });

  test('Select all ticks every song of the list, and then all are selected', () {
    selection().longPress(albumList, albumSongs, 12);
    expect(state().isAllSelected, isFalse);
    selection().selectAll();
    expect(state().selectedIds.toSet(), albumSongs.toSet());
    expect(state().selectedIds, hasLength(albumSongs.length), reason: 'no song twice');
    expect(state().isAllSelected, isTrue);
  });

  test('isAllSelected is false for an empty list', () {
    selection().longPress(albumList, const [], 12);
    expect(state().isAllSelected, isFalse);
  });

  test('the actions get the songs in list order, then songs no longer in the list', () {
    selection().longPress(albumList, albumSongs, 13);
    selection().toggle(10);
    selection().toggle(12);
    expect(state().selectedIds, [13, 10, 12], reason: 'tick order');
    expect(state().selectedInListOrder, [10, 12, 13]);

    selection().updateList(albumList, const [10, 11, 12]);
    expect(state().selectedInListOrder, [10, 12, 13], reason: '13 left the list: last');
  });

  test('updateList follows the list, and ignores another list', () {
    selection().longPress(albumList, albumSongs, 12);
    selection().updateList(playlistList, const [20, 21]);
    expect(state().listSongIds, albumSongs);
    selection().updateList(albumList, const [10, 12]);
    expect(state().listSongIds, [10, 12]);
    expect(state().listKey, albumList);
    expect(state().selectedIds, [12]);
  });

  test('updateList does nothing outside selection mode', () {
    selection().updateList(albumList, albumSongs);
    expect(state(), const SongSelectionState());
  });

  test('exit leaves selection mode', () {
    selection().longPress(albumList, albumSongs, 12);
    selection().exit();
    expect(state().isActive, isFalse);
    expect(state().listKey, isNull);
  });
}
