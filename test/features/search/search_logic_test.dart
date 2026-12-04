import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/search.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/search/recent_searches.dart';
import 'package:music_player/features/search/search_actions.dart';
import 'package:music_player/features/search/search_engine.dart';
import 'package:music_player/features/search/search_view_model.dart';

import '../playlists/playlist_test_kit.dart';
import 'search_test_kit.dart';

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 50));

void main() {
  group('recent searches', () {
    test(
      'newest first, no duplicates ignoring case, at most 6, blanks ignored',
      () {
        var recent = <String>[];
        for (final q in ['a', 'b', 'c', 'd', 'e', 'f', 'g']) {
          recent = addRecentSearch(recent, q);
        }
        expect(recent, ['g', 'f', 'e', 'd', 'c', 'b']);
        expect(addRecentSearch(recent, ' D '), ['D', 'g', 'f', 'e', 'c', 'b']);
        expect(addRecentSearch(recent, '  '), recent);
      },
    );
  });

  group('matchRanges', () {
    test('highlights word matches, accents folded, in the original text', () {
      expect(matchRanges('Éclair de lune', 'ecl'), [(0, 3)]);
      expect(matchRanges('Paper Lanterns', 'pa lan'), [(0, 2), (6, 9)]);
      expect(matchRanges('Straße', 'ss'), [(4, 5)]);
      expect(matchRanges('Glass River', ''), isEmpty);
    });
  });

  test(
    'songs match on title, artist or album; artists and albums group once',
    () {
      const songs = [
        SearchSong(
          id: 1,
          title: 'Paper Lanterns',
          artist: 'Made-Up Band',
          album: 'Night Market',
          albumId: 7,
          durationMs: 1,
        ),
        SearchSong(
          id: 2,
          title: 'Glass River',
          artist: 'Made-Up Band',
          album: 'Night Market',
          albumId: 7,
          durationMs: 1,
        ),
      ];
      final index = SearchIndex(
        buildSearchItems(const SearchSource(songs: songs, playlists: [])),
      );
      final groups = groupHits(index.search('night'));
      expect(groups.keys, [SearchKind.song, SearchKind.album]);
      expect(groups[SearchKind.album]!.single.count, 2);
      expect(albumMatched(songs[0], 'night'), isTrue);
      expect(albumMatched(songs[0], 'paper'), isFalse);
      expect(
        groupHits(index.search('made band'))[SearchKind.artist]!.single.text,
        'Made-Up Band',
      );
    },
  );

  group('view model', () {
    late AppDatabase db;
    late List<int> songIds;
    late ProviderContainer container;
    final played = <(List<int>, int)>[];

    setUp(() async {
      (db, songIds) = await seededDatabase();
      await seedLabels(db, songIds);
      played.clear();
      container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          searchIndexBuilderProvider.overrideWithValue(buildIndexNow),
          searchActionsProvider.overrideWithValue(
            SearchActions(
              onPlaySongs: (ids, {startIndex = 0, shuffle = false}) =>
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

    test(
      'groups results, plays from the tapped song, and remembers the search',
      () async {
        final provider = searchViewModelProvider('Favourites');
        final sub = container.listen(provider, (_, _) {});
        await _settle();
        final viewModel = container.read(provider.notifier);
        expect(sub.read().isLoading, isFalse);
        expect(
          sub.read().browseBy!.languages,
          isEmpty,
          reason: 'fewer than 5 songs per language',
        );
        expect(sub.read().browseBy!.styles.first.songCount, 3);

        viewModel.setQuery('lantern');
        final songs = sub.read().groups[SearchKind.song]!;
        expect(
          [for (final s in songs) s.key],
          ['${songIds[0]}', '${songIds[4]}'],
        );
        expect(
          sub.read().groups[SearchKind.album]!.single.text,
          'Lantern Days',
        );

        viewModel.playSongResult('${songIds[4]}');
        expect(played.single.$2, 1);
        expect(sub.read().recent, ['lantern']);

        viewModel.setQuery('favour');
        expect(
          sub.read().groups[SearchKind.playlist]!.single.key,
          favouritesKey,
        );

        viewModel.setQuery('zzz');
        expect(sub.read().hasNoResults, isTrue);
      },
    );

    test(
      'language filter keeps only songs sung in that language, fixes applied',
      () async {
        final provider = searchViewModelProvider('Favourites');
        final sub = container.listen(provider, (_, _) {});
        await _settle();
        final viewModel = container.read(provider.notifier);
        expect(sub.read().languageFilterCounts, {'ja': 1, 'ko': 2});

        viewModel.toggleLanguageFilter('ko');
        expect(sub.read().groups[SearchKind.song]!.length, 2);
        viewModel.setQuery('paper');
        expect(sub.read().groups[SearchKind.song]!.single.key, '${songIds[0]}');
        viewModel.setQuery('glass');
        expect(sub.read().groups[SearchKind.song]!.single.key, '${songIds[1]}');
        viewModel.setQuery('sunday');
        expect(sub.read().hasNoResults, isTrue);
        viewModel.clearFilters();
        expect(sub.read().groups[SearchKind.song], isNotNull);
      },
    );

    test(
      'with the AI switch off there are no labels, filters or Browse by',
      () async {
        final off = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            searchIndexBuilderProvider.overrideWithValue(buildIndexNow),
            searchAiEnabledProvider.overrideWithValue(false),
          ],
        );
        addTearDown(off.dispose);
        final provider = searchViewModelProvider('Favourites');
        final sub = off.listen(provider, (_, _) {});
        await _settle();
        off.read(provider.notifier).setQuery('k-pop');
        expect(sub.read().browseBy, isNull);
        expect(sub.read().groups[SearchKind.label], isNull);
      },
    );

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
      expect(container.read(recentSearchesStoreProvider).load(), ['glass']);
    });
  });
}
