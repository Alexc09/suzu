import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/shuffle_wiring.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';

import '../features/player_bar/player_test_kit.dart';

void main() {
  late PlayerHarness h;

  setUp(() async => h = await PlayerHarness.start());
  tearDown(() => h.dispose());

  group('a page\'s Shuffle sheet', () {
    test(
      'This playlist plays the list shuffled, named after the list',
      () async {
        final list = h.songIds.sublist(0, 5);
        await startListShuffle(
          h.controller,
          const ShuffleChoice(ShuffleKind.random, ShuffleScope.thisList),
          songIds: list,
          listName: 'Rainy Day Mix',
          wholeLibraryName: 'Whole library',
        );
        expect(h.queue, unorderedEquals(list));
        expect(h.session.listName, 'Rainy Day Mix');
        expect(h.session.shuffleScope, ShuffleScope.thisList);
      },
    );

    test(
      'Whole library plays every song and Playing from says Whole library',
      () async {
        await startListShuffle(
          h.controller,
          const ShuffleChoice(ShuffleKind.random, ShuffleScope.wholeLibrary),
          songIds: h.songIds.sublist(0, 2),
          listName: 'Rainy Day Mix',
          wholeLibraryName: 'Whole library',
        );
        expect(h.queue, unorderedEquals(h.songIds));
        expect(h.session.listName, 'Whole library');
        expect(h.session.shuffleScope, ShuffleScope.wholeLibrary);
        expect(h.session.shuffleKind, ShuffleKind.random);
      },
    );
  });

  group('the Queue / Now playing Shuffle sheet', () {
    setUp(
      () => h.controller.playSongs(
        h.songIds.sublist(0, 3),
        listName: 'Rainy Day Mix',
      ),
    );

    test('a kind for This playlist reorders only the list', () async {
      await changeQueueShuffle(
        h.controller,
        h.session,
        const ShuffleChoice(ShuffleKind.random, ShuffleScope.thisList),
        wholeLibraryName: 'Whole library',
      );
      expect(h.queue, unorderedEquals(h.songIds.sublist(0, 3)));
      expect(h.session.listName, 'Rainy Day Mix');
      expect(h.session.shuffleKind, ShuffleKind.random);
    });

    test(
      'Whole library fills the queue from the library and renames the list',
      () async {
        final current = h.player.state.currentSongId;
        await changeQueueShuffle(
          h.controller,
          h.session,
          const ShuffleChoice(ShuffleKind.random, ShuffleScope.wholeLibrary),
          wholeLibraryName: 'Whole library',
        );
        expect(h.queue, unorderedEquals(h.songIds));
        expect(h.player.state.currentSongId, current);
        expect(h.session.listName, 'Whole library');
      },
    );

    test('Off puts the list back in order', () async {
      await changeQueueShuffle(
        h.controller,
        h.session,
        const ShuffleChoice(ShuffleKind.random, ShuffleScope.thisList),
        wholeLibraryName: 'Whole library',
      );
      await changeQueueShuffle(
        h.controller,
        h.session,
        const ShuffleChoice(ShuffleKind.off, ShuffleScope.thisList),
        wholeLibraryName: 'Whole library',
      );
      expect(h.queue, h.songIds.sublist(0, 3));
      expect(h.session.shuffleKind, ShuffleKind.off);
    });
  });
}
