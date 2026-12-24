import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/data/providers.dart';

import 'player_test_kit.dart';

/// A song that plays at once, with the rest of its list added when it is known.
void main() {
  late PlayerHarness h;
  late List<int> ids;
  late Completer<List<int>> rest;

  setUp(() async {
    h = await PlayerHarness.start();
    ids = h.songIds;
    rest = Completer();
  });
  tearDown(() => h.dispose());

  Future<void> play(int songId, Future<List<int>> Function() findRest) => h.controller.playSongThen(
    songId,
    findRest,
    listName: 'Music map · Calm piano',
    source: ListSource.mapKind,
    listKey: 'calmPiano',
  );

  /// Song 3 plays and its rest is still being looked up. The record holds the end of the call.
  Future<({Future<void> done})> started() async {
    final asked = Completer<void>();
    final done = play(ids[3], () {
      asked.complete();
      return rest.future;
    });
    await asked.future;
    expect(h.queue, [ids[3]]);
    expect(h.player.state.isPlaying, isTrue);
    return (done: done);
  }

  test('the rest follows in its order, is not "added by you" and belongs to the list', () async {
    final call = await started();
    h.player.playEvents.listen((_) => fail('the song plays on'));
    rest.complete([ids[6], ids[1], ids[4]]);
    await call.done;
    final list = [ids[3], ids[6], ids[1], ids[4]];
    expect(h.queue, list);
    expect(h.player.state.currentSongId, ids[3]);
    expect(h.player.state.isPlaying, isTrue);
    expect(h.session.listName, 'Music map · Calm piano');
    expect(h.session.source, ListSource.mapKind);
    expect(h.session.listKey, 'calmPiano');
    expect(h.session.addedByYouSongIds, isEmpty);
    expect(h.session.addedToEndSongIds, isEmpty);

    await h.controller.setShuffle(ShuffleKind.random);
    await h.controller.setShuffle(ShuffleKind.off);
    expect(h.queue, list, reason: 'shuffle off puts the whole list back');
  });

  test('songs that are gone are left out', () async {
    final call = await started();
    await h.container.read(libraryRepositoryProvider).setSongsMissing([ids[6]], isMissing: true);
    rest.complete([ids[6], ids[1]]);
    await call.done;
    expect(h.queue, [ids[3], ids[1]]);
    expect(h.session.listSongIds, [ids[3], ids[1]]);
  });

  final changes = <String, Future<void> Function()>{
    'another list': () => h.controller.playSongs([ids[0], ids[2]], listName: 'Road trip'),
    'the same song from another list': () =>
        h.controller.playSongs([ids[3]], listName: 'Road trip'),
    'another song of the map': () => play(ids[5], () async => const []),
    'Play next': () => h.controller.playNext(ids[7]),
    'a removal': () => h.player.removeItem(0),
  };
  for (final MapEntry(key: name, value: change) in changes.entries) {
    test('$name meanwhile: the rest is dropped', () async {
      final call = await started();
      await change();
      final queue = [...h.queue];
      final session = h.session;
      rest.complete([ids[6], ids[1]]);
      await call.done;
      expect(h.queue, queue);
      expect(h.session, session);
    });
  }

  test('two quick taps on one song add one rest', () async {
    final call = await started();
    final second = play(ids[3], () => rest.future);
    rest.complete([ids[6], ids[1]]);
    await Future.wait([call.done, second]);
    expect(h.queue, [ids[3], ids[6], ids[1]]);
  });

  test('when the rest fails or is empty, the song plays alone', () async {
    for (final findRest in <Future<List<int>> Function()>[
      () async => throw StateError('no sound data'),
      () => throw StateError('no sound data'),
      () async => const [],
    ]) {
      await play(ids[3], findRest);
      expect(h.queue, [ids[3]]);
      expect(h.player.state.isPlaying, isTrue);
      expect(h.session.listSongIds, [ids[3]]);
    }
  });
}
