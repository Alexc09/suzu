import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/search.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/search/search_actions.dart';
import 'package:music_player/features/search/search_backend.dart';
import 'package:music_player/features/search/search_engine.dart';
import 'package:music_player/features/search/search_lyrics_source.dart';
import 'package:music_player/features/search/search_page.dart';
import 'package:music_player/features/search/search_view_model.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../playlists/playlist_test_kit.dart';
import 'search_test_kit.dart';

/// Works out each answer when asked, as the app's isolate does, but holds it back while [isHolding].
class _HoldingBackend extends SameThreadSearchBackend {
  _HoldingBackend() : super(const SearchTuning());

  bool isHolding = false;
  bool failsToLoad = false;
  final List<void Function()> _held = [];

  @override
  Future<void> load(SearchSource source) =>
      failsToLoad ? Future.error(StateError('no index')) : super.load(source);

  @override
  Future<SearchResults?> search(SearchRequest request) {
    if (!isHolding) return super.search(request);
    final answer = Completer<SearchResults?>();
    super.search(request).then((results) => _held.add(() => answer.complete(results)));
    return answer.future;
  }

  int get heldCount => _held.length;

  /// Sends the held answer at [index] (0: the oldest).
  Future<void> release(int index) async {
    _held.removeAt(index)();
    await Future<void>.delayed(Duration.zero);
  }
}

class _Lyrics implements SearchLyricsSource {
  _Lyrics(this.lines);
  final List<SearchLyricLine> lines;
  @override
  Stream<List<SearchLyricLine>> watchLines() => Stream.value(lines);
}

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  group('view model', () {
    late AppDatabase db;
    late List<int> ids;
    late _HoldingBackend backend;
    late ProviderContainer container;
    late ProviderSubscription<SearchState> search;
    late SearchViewModel viewModel;
    final states = <SearchState>[];
    var lyricLines = <SearchLyricLine>[];
    Future<List<SearchListEntry>> Function()? loadSoundMixes;

    Future<void> open() async {
      container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          searchBackendProvider.overrideWithValue(backend),
          searchFactsOnTestThread,
          searchLyricsSourceProvider.overrideWithValue(_Lyrics(lyricLines)),
          searchActionsProvider.overrideWith(
            (ref) => SearchActions(
              loadSoundMixes: loadSoundMixes,
              // As lib/app/wiring/feature_actions.dart.
              loadSmartPlaylists: () async => [
                for (final s in await readSmartPlaylistsNow(ref))
                  SearchListEntry(
                    id: '${s.playlist.id}',
                    name: s.playlist.name,
                    songCount: s.songCount,
                  ),
              ],
            ),
          ),
        ],
      );
      final provider = searchViewModelProvider('Favourites');
      states.clear();
      search = container.listen(provider, (_, next) => states.add(next));
      viewModel = container.read(provider.notifier);
      await _settle();
    }

    setUp(() async {
      db = inMemoryDatabase();
      ids = await seedSongs(db, [
        scannedSong(1, title: 'Lantern one', artist: 'A', album: 'X'),
        scannedSong(2, title: 'Lantern two', artist: 'B', album: 'X'),
        scannedSong(3, title: 'River', artist: 'C', album: 'Y'),
      ]);
      backend = _HoldingBackend();
      lyricLines = [];
      loadSoundMixes = null;
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    List<int> songs() => [
      for (final hit in search.read().groups[SearchKind.song] ?? const []) int.parse(hit.doc.key),
    ];
    List<String> lists() => [
      for (final hit in search.read().groups[SearchKind.playlist] ?? const []) hit.doc.mainText,
    ];

    test('the results stay until the new index has answered', () async {
      await open();
      viewModel.setQuery('lantern');
      states.clear();
      backend.isHolding = true;
      await container.read(favouritesRepositoryProvider).addFavourite(ids[2]);
      await _settle();
      expect(backend.heldCount, 1);
      expect(songs(), [ids[0], ids[1]]);
      await backend.release(0);
      expect(songs(), [ids[0], ids[1]]);
      expect(states.where((s) => s.hasNoResults || s.groups.isEmpty), isEmpty);
    });

    test('an answer from an older index never replaces a newer one', () async {
      await open();
      backend.isHolding = true;
      viewModel.setQuery('lantern'); // Asked before the third lantern came.
      final newIds = await seedSongs(db, [scannedSong(4, title: 'Lantern zoo')]);
      await _settle();
      expect(backend.heldCount, 2);
      await backend.release(1);
      expect(songs(), [ids[0], ids[1], ...newIds]);
      await backend.release(0);
      expect(songs(), [ids[0], ids[1], ...newIds]);
    });

    test('an answer for an older text never replaces a newer one', () async {
      await open();
      backend.isHolding = true;
      viewModel
        ..setQuery('river')
        ..setQuery('lantern');
      await backend.release(1);
      await backend.release(0);
      expect(songs(), [ids[0], ids[1]]);
    });

    test('"No results" waits for the answer for the text shown', () async {
      await open();
      backend.isHolding = true;
      viewModel.setQuery('zzzz');
      expect(search.read().hasNoResults, isFalse);
      await backend.release(0);
      expect(search.read().hasNoResults, isTrue);
      viewModel.setQuery('lantern');
      expect(search.read().hasNoResults, isFalse);
      await backend.release(0);
      expect(songs(), hasLength(2));
    });

    test('"No results" stays while the library changes', () async {
      await open();
      viewModel.setQuery('zzzz');
      states.clear();
      backend.isHolding = true;
      await container.read(favouritesRepositoryProvider).addFavourite(ids[0]);
      await _settle();
      await backend.release(0);
      expect(states.where((s) => !s.hasNoResults), isEmpty);
    });

    test('a deleted song leaves before the new answers', () async {
      lyricLines = [SearchLyricLine(songId: ids[0], text: 'a lantern in the rain')];
      await open();
      viewModel.setQuery('lantern');
      await Future<void>.delayed(Duration(milliseconds: const SearchTuning().lyricsDelayMs + 50));
      expect(search.read().lyricHits, hasLength(1));
      backend.isHolding = true;
      await markMissing(db, [ids[0]]);
      await _settle();
      expect(songs(), [ids[1]]);
      expect(search.read().lyricHits, isEmpty);

      await markMissing(db, [ids[1]]);
      await _settle();
      expect(songs(), isEmpty);
      expect(search.read().hasNoResults, isFalse, reason: 'the new index has not answered yet');
      await backend.release(1);
      expect(search.read().hasNoResults, isTrue);
    });

    test('a good load clears the error of an earlier one', () async {
      await open();
      viewModel.setQuery('lantern');
      backend.failsToLoad = true;
      await container.read(favouritesRepositoryProvider).addFavourite(ids[0]);
      await _settle();
      expect(search.read().loadError, isNotNull);
      backend.failsToLoad = false;
      await container.read(favouritesRepositoryProvider).addFavourite(ids[1]);
      await _settle();
      expect(search.read().loadError, isNull);
      expect(songs(), [ids[0], ids[1]]);
    });

    test('smart playlists: new, renamed, changed, deleted and put back', () async {
      await open();
      // Their songs are worked out in a background isolate.
      Future<void> listsSettle() => Future<void>.delayed(const Duration(milliseconds: 500));
      final smart = container.read(smartPlaylistRepositoryProvider);
      viewModel.setQuery('morning');
      expect(lists(), isEmpty);
      final id = await smart.create('Morning run', const []);
      await listsSettle();
      expect(lists(), ['Morning run']);
      expect(search.read().groups[SearchKind.playlist]!.single.doc.count, 3);

      await smart.updateRules(id, const [
        SmartRule(field: SmartField.artist, op: SmartOp.isAny, values: ['A']),
      ]);
      await listsSettle();
      expect(search.read().groups[SearchKind.playlist]!.single.doc.count, 1);

      await smart.rename(id, 'Evening walk');
      await listsSettle();
      expect(lists(), isEmpty);
      viewModel.setQuery('evening');
      expect(lists(), ['Evening walk']);

      final deleted = await smart.delete(id);
      await listsSettle();
      expect(lists(), isEmpty);
      await smart.restore(deleted!);
      await listsSettle();
      expect(lists(), ['Evening walk']);
    });

    test('normal playlists: new, renamed and deleted', () async {
      await open();
      final playlists = container.read(playlistRepositoryProvider);
      viewModel.setQuery('morning');
      final id = await db.playlistQueries.insertPlaylist('Morning run', DateTime(2026));
      await _settle();
      expect(lists(), ['Morning run']);
      await playlists.rename(id, 'Evening walk');
      await _settle();
      expect(lists(), isEmpty);
      viewModel.setQuery('evening');
      expect(lists(), ['Evening walk']);
      await playlists.delete(id);
      await _settle();
      expect(lists(), isEmpty);
    });

    test('a favourite added while the sound mixes load does not lose them', () async {
      final mixes = Completer<List<SearchListEntry>>();
      loadSoundMixes = () => mixes.future;
      await open();
      await container.read(favouritesRepositoryProvider).addFavourite(ids[0]);
      await _settle();
      mixes.complete(const [SearchListEntry(id: '1', name: 'Calm evening', songCount: 2)]);
      await _settle();
      viewModel.setQuery('calm');
      expect(lists(), ['Calm evening']);
    });
  });

  group('page', () {
    setUpAll(loadAppFonts);

    Future<(AppDatabase, List<int>, _HoldingBackend)> openPage(WidgetTester tester) async {
      usePhoneWindow(tester);
      final (
        db,
        ids,
      ) = await tester.runAsync(() async {
            final db = inMemoryDatabase();
            final ids = await seedSongs(db, [
              for (var i = 1; i <= 60; i++) scannedSong(i, title: 'Lantern $i by the long river'),
            ]);
            return (db, ids);
          })
          as (AppDatabase, List<int>);
      addTearDown(() => closeDatabase(tester, db));
      final backend = _HoldingBackend();
      await tester.pumpWidget(
        pageApp(
          db,
          const SearchPage(),
          overrides: [
            searchBackendProvider.overrideWithValue(backend),
            searchFactsOnTestThread,
            searchLyricsSourceProvider.overrideWithValue(const FixedSearchLyrics([])),
          ],
        ),
      );
      await tester.runAsync(_settle);
      await settle(tester);
      return (db, ids, backend);
    }

    testWidgets('the list keeps its place when a favourite is added', (tester) async {
      final (_, ids, backend) = await openPage(tester);
      await tester.enterText(find.byType(TextField), 'lantern');
      await settle(tester);
      await tester.tap(find.textContaining('See all').first);
      await settle(tester);
      final list = find.byType(CustomScrollView).first;
      await tester.drag(list, const Offset(0, -900));
      await settle(tester);
      double place() => tester
          .state<ScrollableState>(
            find.descendant(of: list, matching: find.byType(Scrollable)).first,
          )
          .position
          .pixels;
      final before = place();
      expect(before, greaterThan(0));
      final container = ProviderScope.containerOf(tester.element(find.byType(SearchPage)));
      backend.isHolding = true;
      await tester.runAsync(
        () => container.read(favouritesRepositoryProvider).addFavourite(ids[3]),
      );
      await settle(tester);
      expect(find.textContaining('No results'), findsNothing);
      expect(place(), before);
      await tester.runAsync(() => backend.release(0));
      await settle(tester);
      expect(place(), before);
    });

    testWidgets('a smart playlist renamed on a page over Search has its new name on Back', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final (
        db,
        id,
      ) = await tester.runAsync(() async {
            final db = inMemoryDatabase();
            await seedSongs(db, [scannedSong(1)]);
            final setup = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
            final id = await setup
                .read(smartPlaylistRepositoryProvider)
                .create('Morning run', const []);
            setup.dispose();
            return (db, id);
          })
          as (AppDatabase, int);
      addTearDown(() => closeDatabase(tester, db));
      await tester.pumpWidget(
        pageApp(
          db,
          const SearchPage(),
          overrides: [
            searchOnTestThread,
            searchFactsOnTestThread,
            searchLyricsSourceProvider.overrideWithValue(const FixedSearchLyrics([])),
            searchActionsProvider.overrideWith(
              (ref) => SearchActions(
                loadSmartPlaylists: () async => [
                  for (final p in await ref.read(smartPlaylistRepositoryProvider).all())
                    SearchListEntry(id: '${p.id}', name: p.name, songCount: 1),
                ],
              ),
            ),
          ],
        ),
      );
      final container = ProviderScope.containerOf(tester.element(find.byType(SearchPage)));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'morning');
      await settle(tester);
      expect(find.textContaining('Morning run', findRichText: true), findsOneWidget);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
      unawaited(navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold())));
      await settle(tester);
      unawaited(container.read(smartPlaylistRepositoryProvider).rename(id, 'Evening morning'));
      await settle(tester);
      navigator.pop();
      await settle(tester);
      expect(find.textContaining('Evening morning', findRichText: true), findsOneWidget);
      expect(find.textContaining('Morning run', findRichText: true), findsNothing);
    });

    testWidgets('a shorter title shows while its old match is still there', (tester) async {
      final (db, ids, backend) = await openPage(tester);
      await tester.enterText(find.byType(TextField), 'river');
      await settle(tester);
      backend.isHolding = true;
      await tester.runAsync(
        () => (db.update(
          db.songs,
        )..where((s) => s.id.equals(ids[0]))).write(const SongsCompanion(title: Value('Sea'))),
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Sea', findRichText: true), findsWidgets);
    });
  });
}
