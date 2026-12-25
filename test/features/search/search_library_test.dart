import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart' show LibraryFacts;
import 'package:music_player/features/search/search_actions.dart';
import 'package:music_player/features/search/search_backend.dart';
import 'package:music_player/features/search/search_engine.dart';
import 'package:music_player/features/search/search_library.dart';

import '../../core/wait_until.dart';
import '../../data/test_kit.dart';
import 'search_test_kit.dart';

void main() {
  test('closed while the labels load: it lets go of the songs and reports no index', () async {
    final db = inMemoryDatabase();
    addTearDown(db.close);
    final container = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
    addTearDown(container.dispose);
    final ids = await seedSongs(db, [scannedSong(1, title: 'Lantern one')]);
    final facts = Completer<LibraryFacts>();
    var isAskedForFacts = false;
    var indexCount = 0;
    final errors = <Object>[];
    final library = SearchLibrary(
      backend: SameThreadSearchBackend(const SearchTuning()),
      favouritesName: 'Favourites',
      isAiEnabled: true,
      loadFacts: () {
        isAskedForFacts = true;
        return facts.future;
      },
      readActions: () => const SearchActions(),
      onSongs: () {},
      onIndexed: () => indexCount++,
      onError: errors.add,
    );
    library.open(
      library: container.read(libraryRepositoryProvider),
      playlists: container.read(playlistRepositoryProvider),
      favourites: container.read(favouritesRepositoryProvider),
      lyrics: FixedSearchLyrics([SearchLyricLine(songId: ids[0], text: 'in the rain')]),
    );
    await waitUntil(() => isAskedForFacts, 'the labels to be asked for');
    expect(library.songsByTitle.single.id, ids[0]);

    library.dispose();
    expect(library.songs, isEmpty);
    expect(library.songsByTitle, isEmpty);
    facts.completeError(StateError('too late'));
    await pumpEventQueue();
    expect(indexCount, 0);
    expect(errors, isEmpty);
  });
}
