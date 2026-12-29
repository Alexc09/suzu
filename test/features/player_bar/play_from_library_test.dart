import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/data/providers.dart';

import 'player_test_kit.dart';

/// A song picked outside any list (Search, Recently played, Most played). User, 2026-12-29: "it
/// should just take that I play from my entire music, so it should shuffle all my music".
void main() {
  late PlayerHarness h;
  late List<int> byTitle;

  setUp(() async {
    h = await PlayerHarness.start(songCount: harnessTitles.length);
    final idByTitle = {for (final (i, title) in harnessTitles.indexed) title: h.songIds[i]};
    byTitle = [
      for (final title in [...harnessTitles]..sort()) idByTitle[title]!,
    ];
  });
  tearDown(() => h.dispose());

  Future<void> play(int songId, {int startPositionMs = 0}) => h.controller.playFromLibrary(
    songId,
    listName: 'Whole library',
    startPositionMs: startPositionMs,
  );

  test('plays the song in the middle of the library, in the library\'s order', () async {
    await play(byTitle[4], startPositionMs: 42000);
    expect(h.queue, byTitle);
    expect(h.player.state.currentSongId, byTitle[4]);
    expect(h.player.state.positionMs, 42000);
    expect(h.session.listName, 'Whole library');
    expect(h.session.source, ListSource.library);
    expect(h.session.isWholeLibrary, isTrue);
    expect(h.session.shuffleKind, ShuffleKind.off);
  });

  for (final kind in [ShuffleKind.random, ShuffleKind.similarity]) {
    test('${kind.name} takes all songs, and off puts the library back', () async {
      await play(byTitle[4]);
      await h.controller.setShuffle(kind);
      expect(h.queue.first, byTitle[4]);
      expect(h.queue, unorderedEquals(byTitle));
      await h.controller.setShuffle(ShuffleKind.off);
      expect(h.queue, byTitle);
      expect(h.player.state.currentSongId, byTitle[4]);
    });
  }

  test(
    'a song missing from the phone is left out; picking it leaves the queue as it was',
    () async {
      final gone = byTitle[2];
      await h.container.read(libraryRepositoryProvider).setSongsMissing([gone], isMissing: true);
      await play(byTitle[4]);
      final present = [...byTitle]..remove(gone);
      expect(h.queue, present);
      expect(h.player.state.currentSongId, byTitle[4]);
      await expectLater(play(gone), throwsStateError);
      expect(h.queue, present);
    },
  );

  test('songs the user queued go, as with every new list', () async {
    await h.controller.playSongs(byTitle.sublist(0, 3), listName: 'Rainy Day Mix');
    await h.controller.playNext(byTitle[7]);
    await play(byTitle[4]);
    expect(h.queue, byTitle);
    expect(h.session.playNextCopies, isEmpty);
  });

  test('a list or a song picked right after it plays instead', () async {
    final first = play(byTitle[1]);
    final second = play(byTitle[5]);
    await Future.wait([first, second]);
    expect(h.player.state.currentSongId, byTitle[5]);
  });
}
