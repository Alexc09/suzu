import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/search/search_backend.dart';
import 'package:music_player/features/search/search_engine.dart';
import 'package:music_player/features/search/search_lyrics_source.dart';
import 'package:music_player/features/search/search_page.dart';
import 'package:music_player/features/search/search_view_model.dart';

import '../../core/ui_test_kit.dart';
import '../../core/wait_until.dart';
import '../../data/test_kit.dart';
import '../playlists/playlist_test_kit.dart';
import 'search_test_kit.dart';

/// Keeps what the index was built from and what was asked, and holds lyrics answers back while
/// [isHoldingLyrics].
class _RecordingBackend extends SameThreadSearchBackend {
  _RecordingBackend() : super(const SearchTuning());

  final List<SearchSource> sources = [];
  final List<SearchRequest> requests = [];
  final Map<String, void Function()> heldLyrics = {};
  bool isHoldingLyrics = false;

  @override
  Future<void> load(SearchSource source) {
    sources.add(source);
    return super.load(source);
  }

  @override
  Future<SearchResults?> search(SearchRequest request) {
    requests.add(request);
    if (!request.isLyrics || !isHoldingLyrics) return super.search(request);
    final answer = Completer<SearchResults?>();
    super.search(request).then((results) {
      heldLyrics[request.query] = () => answer.complete(results);
    });
    return answer.future;
  }
}

/// What typing costs: how often Search's state changes and its page builds per letter, and that the
/// songs are in memory once, only while the page is open.
void main() {
  group('view model', () {
    late AppDatabase db;
    late List<int> ids;
    late _RecordingBackend backend;
    late ProviderContainer container;
    late ProviderSubscription<SearchState> search;
    late SearchViewModel viewModel;
    final states = <SearchState>[];
    final provider = searchViewModelProvider('Favourites');

    setUp(() async {
      db = inMemoryDatabase();
      ids = await seedSongs(db, [
        scannedSong(1, title: 'Lantern one', artist: 'A', album: 'X'),
        scannedSong(2, title: 'River', artist: 'B', album: 'Y'),
      ]);
      backend = _RecordingBackend();
      container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          searchBackendProvider.overrideWithValue(backend),
          searchFactsOnTestThread,
          tuningProvider.overrideWithValue(const Tuning(search: SearchTuning(lyricsDelayMs: 1))),
          searchLyricsSourceProvider.overrideWithValue(
            FixedSearchLyrics([
              SearchLyricLine(songId: ids[0], text: 'a lantern in the rain'),
              SearchLyricLine(songId: ids[1], text: 'down by the river'),
            ]),
          ),
        ],
      );
      states.clear();
      search = container.listen(provider, (_, next) => states.add(next));
      viewModel = container.read(provider.notifier);
      await waitUntil(
        // The first analysis progress makes a new index too.
        () => !search.read().isLoading && container.read(analysisProgressProvider).hasValue,
        'the first index',
      );
      await pumpEventQueue();
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('each letter changes the state four times and asks twice', () async {
      final songsById = search.read().songsById;
      final loadCount = backend.sources.length;
      for (final query in ['l', 'la', 'lan']) {
        states.clear();
        backend.requests.clear();
        viewModel.setQuery(query);
        await waitUntil(() => search.read().lyricsSearch == LyricsSearch.done, 'the lyrics');
        await pumpEventQueue();
        // The text, the main answer, the lyrics that are searched, the lyrics answer.
        expect(states, hasLength(4), reason: query);
        expect([for (final r in backend.requests) r.isLyrics], [false, true]);
      }
      expect(search.read().songsById, same(songsById));
      expect(backend.sources, hasLength(loadCount), reason: 'typing builds no index');
    });

    test('a slow lyrics answer for an older text never replaces a newer one', () async {
      backend.isHoldingLyrics = true;
      viewModel.setQuery('lantern');
      await waitUntil(() => backend.heldLyrics.containsKey('lantern'), 'the first question');
      viewModel.setQuery('river');
      await waitUntil(() => backend.heldLyrics.containsKey('river'), 'the second question');
      backend.heldLyrics['river']!();
      await pumpEventQueue();
      List<int?> lyricSongs() => [for (final hit in search.read().lyricHits) hit.doc.songId];
      expect(lyricSongs(), [ids[1]]);
      backend.heldLyrics['lantern']!();
      await pumpEventQueue();
      expect(lyricSongs(), [ids[1]]);
      expect(search.read().lyricsSearch, LyricsSearch.done);
    });

    test('the page and the index share one list of songs', () {
      final shown = search.read().songsById;
      final indexed = backend.sources.last.songs;
      expect(indexed, hasLength(2));
      for (final song in indexed) {
        expect(shown[song.id], same(song));
      }
    });

    test('nothing is read or built once Search has closed', () async {
      search.close();
      await container.pump();
      expect(container.read(provider.exists), isFalse);
      final loadCount = backend.sources.length;
      await seedSongs(db, [scannedSong(3, title: 'Lantern three')]);
      await container.read(favouritesRepositoryProvider).addFavourite(ids[0]);
      await pumpEventQueue();
      expect(backend.sources, hasLength(loadCount));
    });
  });

  group('page', () {
    setUpAll(loadAppFonts);

    testWidgets('a letter builds the page a fixed number of times', (tester) async {
      usePhoneWindow(tester);
      final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
      await tester.runAsync(() => seedLabels(db, songIds));
      addTearDown(() => closeDatabase(tester, db));
      await tester.pumpWidget(
        pageApp(
          db,
          const SearchPage(),
          overrides: [
            searchOnTestThread,
            searchFactsOnTestThread,
            searchLyricsSourceProvider.overrideWithValue(const FixedSearchLyrics([])),
          ],
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settle(tester);

      final buildsPerLetter = <int>[];
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      for (final query in ['l', 'la', 'lan', 'lant']) {
        var builds = 0;
        debugOnRebuildDirtyWidget = (element, _) {
          if (element.widget is SearchPage) builds++;
        };
        await tester.enterText(find.byType(TextField), query);
        await settle(tester);
        await tester.pump(Duration(milliseconds: const SearchTuning().lyricsDelayMs));
        await settle(tester);
        debugOnRebuildDirtyWidget = null;
        buildsPerLetter.add(builds);
      }
      expect(buildsPerLetter, [2, 2, 2, 2], reason: 'the results, then the lyrics');
    });
  });
}
