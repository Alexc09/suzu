import 'package:flutter_test/flutter_test.dart';

import 'player_test_kit.dart';

/// An Undo tapped after the queue went on must not touch what plays now.
void main() {
  late PlayerHarness h;
  late List<int> ids;
  setUp(() async {
    h = await PlayerHarness.start();
    ids = h.songIds;
  });
  tearDown(() => h.dispose());

  test('Play next of a song from further down, which plays now', () async {
    await h.controller.playSongs(ids, listName: 'Road trip');
    final undo = await h.controller.playNext(ids[6]);
    await h.player.skipToNext();
    await undo();
    expect(h.queue, [ids[0], ids[6], ids[1], ids[2], ids[3], ids[4], ids[5], ids[7]]);
    expect(h.player.state.currentIndex, 1);
  });

  test('Play next of a new song, which plays now', () async {
    await h.controller.playSongs(ids.sublist(0, 3), listName: 'Road trip');
    final undo = await h.controller.playNext(ids[6]);
    await h.player.skipToNext();
    await undo();
    expect(h.player.state.currentSongId, ids[6]);
    expect(h.queue, hasLength(4));
  });

  test('Play next, then another list with that song at that place', () async {
    await h.controller.playSongs(ids, listName: 'Road trip');
    final undo = await h.controller.playNext(ids[6]);
    final other = [ids[0], ids[6], ids[1]];
    await h.controller.playSongs(other, listName: 'Night Drive');
    await undo();
    expect(h.queue, other);
  });

  test('Add to end of a song that plays now', () async {
    await h.controller.playSongs(ids.sublist(0, 2), listName: 'Road trip', startIndex: 1);
    final (_, undo) = await h.controller.addToEnd(ids[6]);
    await h.player.skipToNext();
    await undo();
    expect(h.player.state.currentSongId, ids[6]);
    expect(h.queue, [ids[0], ids[1], ids[6]]);
  });

  test('Remove, then another list', () async {
    await h.controller.playSongs(ids.sublist(0, 4), listName: 'Road trip');
    final undo = await h.controller.removeAt(2);
    await h.controller.playSongs(ids.sublist(4), listName: 'Night Drive');
    await undo();
    expect(h.queue, ids.sublist(4));
  });

  test('with an empty queue, Undo of the first song added empties it again', () async {
    final undoNext = await h.controller.playNext(ids[2]);
    await undoNext();
    expect(h.queue, isEmpty);
    final (_, undoEnd) = await h.controller.addToEnd(ids[2]);
    await undoEnd();
    expect(h.queue, isEmpty);
  });

  test('Remove still comes back while a later song plays', () async {
    await h.controller.playSongs(ids, listName: 'Road trip');
    final undo = await h.controller.removeAt(2);
    await h.player.skipToIndex(4);
    await undo();
    expect(h.queue, ids);
    expect(h.player.state.currentSongId, ids[5]);
  });

  test('Add to end and Play next still come undone after another song was added last', () async {
    await h.controller.playSongs(ids.sublist(0, 3), listName: 'Road trip');
    final undoNext = await h.controller.playNext(ids[4]);
    final (_, undoEnd) = await h.controller.addToEnd(ids[5]);
    await h.controller.addToEnd(ids[6]);
    await undoEnd();
    expect(h.queue, [ids[0], ids[4], ids[1], ids[2], ids[6]]);
    await undoNext();
    expect(h.queue, [ids[0], ids[1], ids[2], ids[6]], reason: 'only added songs are gone');
  });
}
