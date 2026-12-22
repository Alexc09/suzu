import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/data/providers.dart';

import 'player_test_kit.dart';

/// A song deleted from the phone keeps its row, marked missing. It must not get into the queue.
void main() {
  late PlayerHarness h;
  late List<int> ids;
  late int gone;
  setUp(() async {
    h = await PlayerHarness.start();
    ids = h.songIds;
    gone = ids[6];
    await h.container.read(libraryRepositoryProvider).setSongsMissing([gone], isMissing: true);
  });
  tearDown(() => h.dispose());

  test('starting a list leaves it out', () async {
    await h.controller.playSongs([gone, ids[0], ids[1]], listName: 'Road trip', startIndex: 1);
    expect(h.queue, [ids[0], ids[1]]);
    expect(h.player.state.currentSongId, ids[0]);
    await h.controller.playShuffled(
      [gone, ids[2], ids[3]],
      listName: 'Road trip',
      kind: ShuffleKind.random,
    );
    expect(h.queue, unorderedEquals([ids[2], ids[3]]));
    await expectLater(h.controller.playSongs([gone], listName: 'Gone'), throwsStateError);
    expect(h.session.listName, 'Road trip');
  });

  test('adding songs leaves it out; with only that one, nothing changes', () async {
    await h.controller.playSongs(ids.sublist(0, 2), listName: 'Road trip');
    await h.controller.playAllNext([gone, ids[2]]);
    await h.controller.addAllToEnd([ids[3], gone]);
    final queue = [ids[0], ids[2], ids[1], ids[3]];
    expect(h.queue, queue);
    final session = h.session;

    expect(await h.controller.playAllNext([gone]), isNull);
    expect(await h.controller.addAllToEnd([gone]), isNull);
    await expectLater(h.controller.playNext(gone), throwsStateError);
    await expectLater(h.controller.addToEnd(gone), throwsStateError);
    expect(h.queue, queue);
    expect(h.session, session, reason: 'no song is marked as added');
  });
}
