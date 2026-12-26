import 'dart:async';
import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/search.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/recent_searches_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/search/search_actions.dart';
import 'package:music_player/features/search/search_backend.dart';
import 'package:music_player/features/search/search_blocks.dart';
import 'package:music_player/features/search/search_engine.dart';
import 'package:music_player/features/search/search_lyrics_source.dart';
import 'package:music_player/features/search/search_view_model.dart';

import '../../core/wait_until.dart';
import '../../data/full_phone.dart';
import '../../data/test_kit.dart';
import '../playlists/playlist_test_kit.dart';
import 'search_test_kit.dart';

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 50));

const korean = SearchBlockKey(SearchBlockKind.language, 'ko');
const japanese = SearchBlockKey(SearchBlockKind.language, 'ja');

const _songs = [
  SearchSong(
    id: 1,
    title: 'Paper Lanterns',
    artist: 'Made-Up Band',
    album: 'Night Market',
    albumId: 7,
    durationMs: 1,
    folder: 'Rainy Days',
  ),
  SearchSong(
    id: 2,
    title: 'Glass River',
    artist: 'Made-Up Band',
    album: 'Night Market',
    albumId: 7,
    durationMs: 1,
  ),
  SearchSong(id: 3, title: 'Straße', artist: '', album: '', albumId: 8, durationMs: 1),
];

SearchCatalog _catalog({List<SearchLyricLine> lines = const []}) => SearchCatalog(
  SearchSource(songs: _songs, playlists: const [], lyricLines: lines),
  const SearchTuning(),
);

void main() {
  test('"Unknown Artist" and "<unknown>" make no artist result (R2-F09)', () {
    final docs = buildSearchDocs(
      const SearchSource(
        songs: [
          SearchSong(
            id: 1,
            title: 'A',
            artist: 'Unknown Artist',
            album: '',
            albumId: 1,
            durationMs: 1,
          ),
          SearchSong(id: 2, title: 'B', artist: '<unknown>', album: '', albumId: 1, durationMs: 1),
          SearchSong(
            id: 3,
            title: 'C',
            artist: 'Made-Up Band',
            album: '',
            albumId: 1,
            durationMs: 1,
          ),
        ],
        playlists: [],
      ),
    );
    expect(
      [
        for (final doc in docs)
          if (doc.kind == SearchKind.artist) doc.key,
      ],
      ['Made-Up Band'],
    );
  });

  test('one album with two MediaStore album ids is one result, as in Library (R3-A03)', () {
    SearchSong song(int id, String album, int albumId) => SearchSong(
      id: id,
      title: 'T$id',
      artist: 'X',
      album: album,
      albumId: albumId,
      durationMs: 1,
    );
    final docs = buildSearchDocs(
      SearchSource(
        songs: [
          song(1, 'Made-Up Suite', 4),
          song(2, 'Made-Up Suite', 4),
          song(3, 'Made-Up Suite ', 9),
          song(4, 'Made-Up Suite', 9),
        ],
        playlists: const [],
      ),
    );
    final albums = [
      for (final doc in docs)
        if (doc.kind == SearchKind.album) doc,
    ];
    expect([for (final album in albums) (album.mainText, album.count)], [('Made-Up Suite', 4)]);
    expect(albumIdOfKey(albums.single.key), 4, reason: 'the first song\'s album id opens it');
  });

  test('highlights map back to the original text', () {
    final catalog = _catalog();
    final river = catalog.search(const SearchRequest('glass riv'));
    final hit = river.groups[SearchKind.song]!.single;
    expect(matchRanges(hit, songTitleField), [(0, 5), (6, 9)]);
    final ss = catalog.search(const SearchRequest('ss'));
    expect(
      matchRanges(
        ss.groups[SearchKind.song]!.firstWhere((hit) => hit.doc.key == '3'),
        songTitleField,
      ),
      [(4, 5)],
      reason: '"ß" folds to "ss"',
    );
  });

  test('songs match on title, artist, album or folder; artists and albums group once', () {
    final catalog = _catalog();
    final groups = catalog.search(const SearchRequest('night')).groups;
    expect(groups.keys, [SearchKind.song, SearchKind.album]);
    expect(groups[SearchKind.album]!.single.doc.count, 2);
    final paper = groups[SearchKind.song]!.first;
    expect(matchRanges(paper, songAlbumField), [(0, 5)]);
    expect(matchRanges(paper, songTitleField), isEmpty);
    expect(
      catalog
          .search(const SearchRequest('made band'))
          .groups[SearchKind.artist]!
          .single
          .doc
          .mainText,
      'Made-Up Band',
    );
    final rainy = catalog.search(const SearchRequest('rainy')).groups;
    expect(rainy.keys, [SearchKind.song], reason: 'no folder group');
    expect(rainy[SearchKind.song]!.single.doc.key, '1');
  });

  test('the typo line reads the typed words as the best result did', () {
    final catalog = _catalog();
    final hits = catalog.search(const SearchRequest('galss rivr')).groups;
    final best = hits[SearchKind.song]!.first;
    expect(fixedQueryOf(best, 'galss rivr'), 'glass river');
    final exact = catalog.search(const SearchRequest('glass')).groups;
    expect(fixedQueryOf(exact[SearchKind.song]!.first, 'glass'), isNull);
  });

  test('lyric lines of songs in the library are searched apart', () {
    final catalog = _catalog(
      lines: const [
        SearchLyricLine(songId: 2, text: 'Down by the glass river', startMs: 40000),
        SearchLyricLine(songId: 99, text: 'A river of a missing song'),
      ],
    );
    expect(
      catalog.search(const SearchRequest('down')).groups,
      isEmpty,
      reason: 'lyrics are not in the main results',
    );
    final lyrics = catalog.search(const SearchRequest('river', isLyrics: true));
    final line = lyrics.groups[SearchKind.lyric]!.single;
    expect(line.doc.songId, 2);
    expect(line.doc.startMs, 40000);
  });

  group('background isolate', () {
    test('loads, answers, and drops queries a newer one replaced', () async {
      final backend = IsolateSearchBackend(const SearchTuning());
      addTearDown(backend.dispose);
      await backend.load(const SearchSource(songs: _songs, playlists: []));
      final first = backend.search(const SearchRequest('paper'));
      final replaced = backend.search(const SearchRequest('glass'));
      final latest = backend.search(const SearchRequest('river'));
      final lyrics = backend.search(const SearchRequest('river', isLyrics: true));
      final results = await Future.wait([first, replaced, latest, lyrics]);
      expect(results[0]!.groups[SearchKind.song]!.single.doc.key, '1');
      expect(results[1], isNull, reason: 'replaced before it ran');
      expect(results[2]!.groups[SearchKind.song]!.single.doc.key, '2');
      expect(results[3]!.groups, isEmpty, reason: 'no lyrics loaded');
    });

    test('closed while it starts or answers: every call still ends', () async {
      final starting = IsolateSearchBackend(const SearchTuning());
      final load = starting.load(const SearchSource(songs: _songs, playlists: []));
      final early = starting.search(const SearchRequest('paper'));
      starting.dispose();
      await load;
      expect(await early, isNull);

      final answering = IsolateSearchBackend(const SearchTuning());
      await answering.load(const SearchSource(songs: _songs, playlists: []));
      final running = answering.search(const SearchRequest('paper'));
      final waiting = answering.search(const SearchRequest('river'));
      answering.dispose();
      expect(await Future.wait([running, waiting]), [null, null]);
      expect(await answering.search(const SearchRequest('paper')), isNull);
    });

    test(
      'the index lives as long as the Search page, and the next opening builds its own',
      () async {
        final (db, songIds) = await seededDatabase();
        await seedLabels(db, songIds);
        final container = ProviderContainer(
          overrides: [databaseProvider.overrideWithValue(db), searchFactsOnTestThread],
        );
        addTearDown(() async {
          container.dispose();
          await db.close();
        });
        final provider = searchViewModelProvider('Favourites');

        Future<SearchBackend> openAndSearch() async {
          final page = container.listen(provider, (_, _) {});
          final backend = container.read(searchBackendProvider);
          await waitUntil(() => !page.read().isLoading, 'the index');
          final title = page.read().songsById.values.first.title;
          container.read(provider.notifier).setQuery(title);
          await waitUntil(() => page.read().groups.isNotEmpty, 'the results');
          expect(container.read(searchBackendProvider), same(backend));
          container.read(provider.notifier).setQuery('$title x'); // its answer is still under way
          page.close();
          await container.pump();
          return backend;
        }

        final first = await openAndSearch();
        expect(await first.search(const SearchRequest('a')), isNull, reason: 'closed');
        final second = await openAndSearch();
        expect(second, isNot(same(first)));
        expect(await second.search(const SearchRequest('a')), isNull, reason: 'closed');
      },
    );
  });

  group('view model', () {
    late AppDatabase db;
    late List<int> songIds;
    late ProviderContainer container;
    late FullPhone phone;
    final played = <(List<int>, int)>[];

    setUp(() async {
      phone = FullPhone();
      (db, songIds) = await seededDatabase(phone.database);
      await seedLabels(db, songIds);
      played.clear();
      container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          searchOnTestThread,
          searchFactsOnTestThread,
          searchActionsProvider.overrideWithValue(
            SearchActions(
              onPlaySongs: (ids, {startIndex = 0, shuffle = false, listName}) =>
                  played.add((ids, startIndex)),
            ),
          ),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('Browse by counts follow newly saved AI tags', () async {
      // Song 5 is not analysed yet.
      await (db.delete(db.songAnalysis)..where((row) => row.songId.equals(songIds[4]))).go();
      final provider = searchViewModelProvider('Favourites');
      final sub = container.listen(provider, (_, _) {});
      await _settle();
      expect(sub.read().browseBy!.analysedSongCount, 4);
      expect(sub.read().browseBy!.isAnalysing, isTrue);
      expect(sub.read().browseBy!.isAnalysisActive, isFalse);

      await seedAnalysis(db, songIds[4], embedding: axisEmbedding(0, Random(2)));
      container.read(analysisResultsRevisionProvider.notifier).bump();
      await _settle();

      expect(sub.read().browseBy!.analysedSongCount, 5);
      expect(sub.read().browseBy!.isAnalysing, isFalse);
    });

    test('groups results, plays from the tapped song, and remembers the search', () async {
      final provider = searchViewModelProvider('Favourites');
      final sub = container.listen(provider, (_, _) {});
      await _settle();
      final viewModel = container.read(provider.notifier);
      expect(sub.read().isLoading, isFalse);
      expect(sub.read().browseBy!.languages, isEmpty, reason: 'fewer than 5 songs per language');
      expect(sub.read().browseBy!.styles.first.songCount, 3);

      viewModel.setQuery('lantern');
      final songs = sub.read().groups[SearchKind.song]!;
      expect(
        [for (final s in songs) s.doc.key],
        ['${songIds[4]}', '${songIds[0]}'],
        reason: 'album "Lantern Days" starts with it (4), beats a title word start (3.5)',
      );
      expect(sub.read().groups[SearchKind.album]!.single.doc.mainText, 'Lantern Days');

      viewModel.playSongResult('${songIds[0]}');
      expect(played.single.$2, 1);
      expect(sub.read().recent, ['lantern']);

      viewModel.setQuery('favour');
      expect(sub.read().groups[SearchKind.playlist]!.single.doc.key, favouritesKey);

      viewModel.setQuery('zzz');
      expect(sub.read().hasNoResults, isTrue);
    });

    test('a language block keeps only songs sung in that language, fixes applied', () async {
      final provider = searchViewModelProvider('Favourites');
      final sub = container.listen(provider, (_, _) {});
      await _settle();
      final viewModel = container.read(provider.notifier);
      final sets = sub.read().labelSets!;
      expect(sets.idsOf(korean), {songIds[0], songIds[1]}, reason: 'song 5 is unsure');
      expect(sets.idsOf(SearchBlockKey.instrumental), {songIds[2]});

      viewModel.addBlock(korean);
      expect(sub.read().songCount, 2);
      viewModel.setQuery('paper');
      expect(sub.read().groups[SearchKind.song]!.single.doc.key, '${songIds[0]}');
      viewModel.setQuery('glass');
      expect(sub.read().groups[SearchKind.song]!.single.doc.key, '${songIds[1]}');
      viewModel.setQuery('sunday');
      expect(sub.read().hasNoResults, isTrue);
      viewModel.clearBlocks();
      expect(sub.read().groups[SearchKind.song], isNotNull);
    });

    test('blocks alone list songs in the order of Library by title', () async {
      final provider = searchViewModelProvider('Favourites');
      final sub = container.listen(provider, (_, _) {});
      await _settle();
      container.read(provider.notifier)
        ..addBlock(korean)
        ..addBlock(japanese);
      final library = container.read(libraryRepositoryProvider);
      Future<List<int>> shownAfter(List<String> titles) async {
        await library.updateSongRows({
          songIds[0]: SongsCompanion(title: Value(titles[0])),
          songIds[1]: SongsCompanion(title: Value(titles[1])),
          songIds[3]: SongsCompanion(title: Value(titles[2])),
        });
        await _settle();
        return [for (final hit in sub.read().groups[SearchKind.song]!) int.parse(hit.doc.key)];
      }

      final [first, second, _, third, ...] = songIds;
      expect(await shownAfter(['zebra', 'Élan', 'Fox']), [second, third, first]);
      expect(await shownAfter(['Track 10', '"Track 2"', 'apple']), [third, second, first]);
      expect(await shownAfter(['Same', 'same', 'Same']), [first, second, third]);
    });

    test('blocks join left to right; a block of the same kind joins with "or"', () async {
      final provider = searchViewModelProvider('Favourites');
      final sub = container.listen(provider, (_, _) {});
      await _settle();
      final viewModel = container.read(provider.notifier);
      ids() => {for (final hit in sub.read().groups[SearchKind.song] ?? []) int.parse(hit.doc.key)};

      viewModel.addBlock(korean);
      viewModel.addBlock(japanese);
      expect(sub.read().blocks.last.join, SearchJoin.or);
      expect(ids(), {songIds[0], songIds[1], songIds[3]});
      viewModel.addBlock(SearchBlockKey.instrumental);
      expect(sub.read().blocks.last.join, SearchJoin.and);
      expect(sub.read().hasNoResults, isTrue, reason: '(Korean or Japanese) and instrumental');
      viewModel.flipJoin(2);
      expect(ids(), {songIds[0], songIds[1], songIds[2], songIds[3]});
      viewModel.removeBlock(korean);
      expect(ids(), {songIds[2], songIds[3]});
    });

    test('a full phone at hiding a language: its pin that was taken away first is back', () async {
      final provider = searchViewModelProvider('Favourites');
      container.listen(provider, (_, _) {});
      await _settle();
      final labels = container.read(labelsRepositoryProvider);
      await labels.pin(LabelKind.language, 'ko');
      phone.isFullForNewRows = true;
      await expectLater(container.read(provider.notifier).hideLanguage('ko'), throwsException);
      expect([for (final pin in await labels.watchPinnedLabels().first) pin.label], ['ko']);
    });

    test(
      'hiding a language takes it out of Browse by and the offers; Undo brings it back',
      () async {
        final provider = searchViewModelProvider('Favourites');
        final sub = container.listen(provider, (_, _) {});
        await _settle();
        final viewModel = container.read(provider.notifier);
        expect(sub.read().labelSets!.offers.map((o) => o.key), contains(korean));

        final labels = container.read(labelsRepositoryProvider);
        await labels.pin(LabelKind.language, 'ko');
        await labels.pin(LabelKind.style, 'Made-up style');
        Future<List<String>> pins() async => [
          for (final pin in await labels.watchPinnedLabels().first) pin.label,
        ];

        final undo = await viewModel.hideLanguage('ko');
        await _settle();
        expect(await pins(), ['Made-up style']);
        expect(sub.read().labelSets!.offers.map((o) => o.key), isNot(contains(korean)));
        expect(sub.read().labelSets!.idsOf(korean), hasLength(2), reason: 'its songs stay');

        await undo();
        await _settle();
        expect(sub.read().labelSets!.offers.map((o) => o.key), contains(korean));
        expect(await pins(), ['ko', 'Made-up style'], reason: 'the pin is back where it was');
      },
    );

    test('with the AI switch off there are no labels, blocks or Browse by', () async {
      final off = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          searchOnTestThread,
          searchFactsOnTestThread,
          aiEnabledProvider.overrideWithValue(false),
          searchActionsProvider.overrideWithValue(
            SearchActions(
              loadSoundMixes: () async => [
                const SearchListEntry(id: '1', name: 'Rated mix', songCount: 2),
              ],
              loadSmartPlaylists: () async => [
                const SearchListEntry(id: '4', name: 'Rated', songCount: 1),
              ],
            ),
          ),
        ],
      );
      addTearDown(off.dispose);
      final provider = searchViewModelProvider('Favourites');
      final sub = off.listen(provider, (_, _) {});
      await _settle();
      off.read(provider.notifier).setQuery('rated');
      await _settle();
      expect(
        [for (final hit in sub.read().groups[SearchKind.playlist] ?? const []) hit.doc.mainText],
        ['Rated'],
        reason: 'smart playlists stay, sound mixes do not',
      );
      off.read(provider.notifier).setQuery('k-pop');
      expect(sub.read().browseBy, isNull);
      expect(sub.read().labelSets, isNull);
      off.read(provider.notifier).addBlock(korean);
      expect(sub.read().hasBlocks, isFalse, reason: 'blocks are not applied with AI off');
    });

    test('lyrics come after a pause, follow the filters, and play from the line', () async {
      final lines = StreamController<List<SearchLyricLine>>();
      final lyricPlays = <(int, int?)>[];
      final withLyrics = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          searchOnTestThread,
          searchFactsOnTestThread,
          tuningProvider.overrideWithValue(const Tuning(search: SearchTuning(lyricsDelayMs: 200))),
          searchLyricsSourceProvider.overrideWithValue(_LyricsFrom(lines.stream)),
          searchActionsProvider.overrideWithValue(
            SearchActions(
              onPlayFromLyricLine: (songId, startMs) => lyricPlays.add((songId, startMs)),
            ),
          ),
        ],
      );
      addTearDown(() {
        withLyrics.dispose();
        lines.close();
      });
      final provider = searchViewModelProvider('Favourites');
      final sub = withLyrics.listen(provider, (_, _) {});
      await _settle();
      expect(sub.read().isLoading, isTrue, reason: 'waits for the lyrics');
      lines.add([
        SearchLyricLine(songId: songIds[0], text: 'Lights over the harbour'),
        SearchLyricLine(songId: songIds[1], text: 'Harbour lights at night', startMs: 40000),
      ]);
      await _settle();
      final viewModel = withLyrics.read(provider.notifier);

      viewModel.setQuery('harbour');
      expect(sub.read().lyricsSearch, LyricsSearch.searching);
      expect(sub.read().hasNoResults, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(sub.read().lyricsSearch, LyricsSearch.done);
      expect(
        [for (final hit in sub.read().lyricHits) hit.doc.songId],
        [songIds[1], songIds[0]],
        reason: 'the line that starts with it first',
      );
      expect(sub.read().hasNoResults, isFalse);

      viewModel.addBlock(korean); // songs 1 and 2 are Korean
      expect(sub.read().lyricHits, hasLength(2));
      viewModel.removeBlock(korean);
      viewModel.addBlock(japanese);
      expect(sub.read().lyricHits, isEmpty);
      viewModel.clearBlocks();

      viewModel.playLyricResult(sub.read().lyricHits.first);
      expect(lyricPlays.single, (songIds[1], 40000));
      expect(sub.read().recent, ['harbour']);

      viewModel.setQuery('harbr');
      expect(sub.read().lyricsSearch, LyricsSearch.searching);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(sub.read().lyricHits, hasLength(2), reason: 'one typo away');
      expect(sub.read().fixedQuery, 'harbour', reason: 'no other results');

      viewModel.setQuery('zzzz');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(sub.read().lyricsSearch, LyricsSearch.done);
      expect(sub.read().lyricHits, isEmpty);
      expect(sub.read().hasNoResults, isTrue);
    });

    test('a typo fix shows "Showing results for"', () async {
      final provider = searchViewModelProvider('Favourites');
      final sub = container.listen(provider, (_, _) {});
      await _settle();
      final viewModel = container.read(provider.notifier);
      viewModel.setQuery('papr lantrens');
      expect(sub.read().groups[SearchKind.song]!.first.doc.key, '${songIds[0]}');
      expect(sub.read().fixedQuery, 'paper lanterns');
      viewModel.setQuery('paper');
      expect(sub.read().fixedQuery, isNull);
      viewModel.setQuery('classic');
      expect(
        sub.read().groups[SearchKind.song]!.single.doc.key,
        '${songIds[2]}',
        reason: 'found by its folder',
      );
    });

    test('Undo of clearing the recent searches works after Search has closed', () async {
      final provider = searchViewModelProvider('Favourites');
      final sub = container.listen(provider, (_, _) {});
      await _settle();
      final viewModel = container.read(provider.notifier)
        ..setQuery('glass')
        ..rememberQuery();
      final cleared = viewModel.clearRecent();
      sub.close();
      await _settle();
      expect(container.read(provider.exists), isFalse);
      viewModel.restoreRecent(cleared);
      await _settle();
      expect(await container.read(savedRecentSearchesProvider).load(), ['glass']);
    });

    test('a search after a restore keeps the settings changed since the restore', () async {
      final store = InMemorySettingsStore({'themeMode': 'light'});
      final phone = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sharedSettingsStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(phone.dispose);
      final provider = searchViewModelProvider('Favourites');
      final sub = phone.listen(provider, (_, _) {});
      await _settle();
      final viewModel = phone.read(provider.notifier)
        ..setQuery('before')
        ..rememberQuery();
      await _settle();

      // What a restore does while Search stays open below it, then a change in Settings.
      await SavedRecentSearches(KeyValueSettings(store)).clear();
      phone.invalidate(keyValueSettingsProvider);
      await phone.read(keyValueSettingsProvider).write('themeMode', 'dark');
      await _settle();
      expect(sub.read().recent, isEmpty, reason: 'the restored list');
      viewModel
        ..setQuery('glass')
        ..rememberQuery();
      await _settle();
      expect(store.saved['themeMode'], 'dark');
      expect(await phone.read(savedRecentSearchesProvider).load(), ['glass']);
    });

    test('recent searches clear with Undo', () async {
      final provider = searchViewModelProvider('Favourites');
      final sub = container.listen(provider, (_, _) {});
      await _settle();
      final viewModel = container.read(provider.notifier);
      viewModel.setQuery('glass');
      viewModel.rememberQuery();
      final cleared = viewModel.clearRecent();
      expect(sub.read().recent, isEmpty);
      viewModel.restoreRecent(cleared);
      await _settle();
      expect(await container.read(savedRecentSearchesProvider).load(), ['glass']);
      // Saved on the phone: a new Search screen shows it again.
      container.invalidate(provider);
      await _settle();
      expect(sub.read().recent, ['glass']);
    });
  });
}

class _LyricsFrom implements SearchLyricsSource {
  _LyricsFrom(this._lines);
  final Stream<List<SearchLyricLine>> _lines;

  @override
  Stream<List<SearchLyricLine>> watchLines() => _lines;
}
