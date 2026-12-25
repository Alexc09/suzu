import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/widgets/app_top_bar.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';
import 'package:music_player/core/widgets/suzu_wordmark.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/home/home_host.dart';
import 'package:music_player/features/home/home_page.dart';
import 'package:music_player/features/home/home_state.dart';
import 'package:music_player/features/home/home_view_model.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/library/library_tabs_row.dart';
import 'package:music_player/features/playlists/playlists_actions.dart';
import 'package:music_player/features/playlists/playlists_page.dart';
import 'package:music_player/features/search/search_page.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/progressions/detected_progressions.dart';

import '../core/ui_test_kit.dart';
import '../features/home/home_test_kit.dart';
import '../features/playlists/playlist_test_kit.dart';
import '../features/search/search_test_kit.dart';

/// The main tabs and Search have the small top bar (design change 2026-12-05): the title (Home: the
/// wordmark) is always in the bar at 22 dp, there is no large title, and the content starts
/// right under the bar.

class _FixedHomeViewModel extends HomeViewModel {
  @override
  Future<HomeState> build() async => const HomeState(
    hasMusicAccess: true,
    songCount: 40,
    analysedSongCount: 40,
    recentlyPlayed: [],
    favourites: [],
    favouriteCount: 0,
    mostPlayed: [],
    hasHistory: false,
  );
}

final _topBar = find.byType(AppTopBar);

Finder _inTopBar(Finder finder) => find.descendant(of: _topBar, matching: finder);

/// The bar itself, without the tabs or the search box that stay under it.
double _topBarBottom(WidgetTester tester) =>
    tester.getTopLeft(_topBar).dy +
    MediaQuery.paddingOf(tester.element(_topBar)).top +
    AppSizes.topBarHeight;

/// The bar shows [title] at 22 dp as a heading, and no page has a large title.
void _expectSmallTopBar(WidgetTester tester, String title) {
  final titleText = _inTopBar(find.text(title));
  expect(titleText, findsOneWidget);
  expect(tester.widget<Text>(titleText).style?.fontSize, 22);
  expect(tester.getSemantics(titleText), isSemantics(label: title, isHeader: true));
  expect(find.byType(LargePageTitle), findsNothing);
  expect(find.text(title), findsOneWidget, reason: 'no second, large title on the page');
}

/// Lets drift streams and background isolates finish, then settles frames.
Future<void> _settleWithIsolates(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }
}

/// A short phone, so the few made-up rows are enough to scroll.
void _useShortWindow(WidgetTester tester) =>
    tester.view.physicalSize = const Size(412, 480) * tester.view.devicePixelRatio;

/// Lets the drag's fling and Android's stretch effect finish.
Future<void> _settleScroll(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(loadAppFonts);

  for (final variant in themeVariants) {
    testWidgets('Home: wordmark in the top bar only (${variant.name})', (tester) async {
      usePhoneWindow(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            homeViewModelProvider.overrideWith(_FixedHomeViewModel.new),
            homeHostProvider.overrideWithValue(FakeHomeHost()),
            aiEnabledProvider.overrideWithValue(false),
            detectedProgressionCountProvider.overrideWithValue(null),
            libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
          ],
          child: themedApp(
            const HomePage(),
            brightness: variant.brightness,
            textScale: variant.textScale,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SuzuWordmark), findsOneWidget, reason: 'the body has no wordmark');
      expect(_inTopBar(find.byType(SuzuWordmark)), findsOneWidget);
      expect(
        tester.getSemantics(_inTopBar(find.text('Suzu'))),
        isSemantics(label: 'Suzu', isHeader: true),
      );
      expect(find.byType(LargePageTitle), findsNothing);
      final firstSection = tester.getTopLeft(find.text('Recently played')).dy;
      expect(firstSection - _topBarBottom(tester), lessThan(24 * variant.textScale));
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    testWidgets('Library: title in the bar, tabs right under it (${variant.name})', (tester) async {
      usePhoneWindow(tester);
      final handle = tester.ensureSemantics();
      final (db, _) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
      await tester.pumpWidget(
        pageApp(
          db,
          const LibraryPage(),
          overrides: [
            libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
            playerServiceProvider.overrideWithValue(FakePlayerService()),
          ],
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await _settleWithIsolates(tester);
      _expectSmallTopBar(tester, 'Library');
      expect(tester.getTopLeft(find.byType(LibraryTabsRow)).dy, _topBarBottom(tester));
      expect(find.text('Paper Lanterns'), findsOneWidget);

      await expectAccessibleTapTargets(tester);

      _useShortWindow(tester);
      await _settleWithIsolates(tester);
      final songBefore = tester.getTopLeft(find.text('Paper Lanterns')).dy;
      await tester.drag(find.text('Paper Lanterns'), const Offset(0, -300));
      await _settleScroll(tester);
      expect(tester.getTopLeft(find.text('Paper Lanterns')).dy, lessThan(songBefore));
      expect(
        tester.getTopLeft(find.byType(LibraryTabsRow)).dy,
        _topBarBottom(tester),
        reason: 'the tabs stay under the bar',
      );
      expect(tester.takeException(), isNull);
      handle.dispose();
      await closeDatabase(tester, db);
    });

    testWidgets('Playlists: title and More options in the top bar (${variant.name})', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final handle = tester.ensureSemantics();
      final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
      await tester.runAsync(() async {
        final repo = PlaylistRepository(db, systemClock);
        final id = await repo.create('Road trip');
        await repo.addSongs(id, [songIds[0]]);
      });
      var exportCount = 0;
      await tester.pumpWidget(
        pageApp(
          db,
          const PlaylistsPage(),
          overrides: [
            playlistsActionsProvider.overrideWithValue(
              PlaylistsActions(onExportAllPlaylists: (_) => exportCount++),
            ),
          ],
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await settle(tester);
      _expectSmallTopBar(tester, 'Playlists');
      final more = _inTopBar(find.byTooltip('More options'));
      expect(more, findsOneWidget);
      expect(
        tester.getCenter(more).dx,
        greaterThan(tester.getCenter(_inTopBar(find.byTooltip('Search'))).dx),
        reason: 'right of Search',
      );
      final newPlaylist = tester.getTopLeft(find.text('New playlist')).dy;
      expect(newPlaylist - _topBarBottom(tester), lessThan(40 * variant.textScale));
      await expectAccessibleTapTargets(tester);

      await tester.tap(more);
      await settle(tester);
      await tester.tap(find.text('Export all playlists'));
      await settle(tester);
      expect(exportCount, 1);
      expect(tester.takeException(), isNull);
      handle.dispose();
      await closeDatabase(tester, db);
    });

    testWidgets('Search: title in the bar, field pinned under it (${variant.name})', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final handle = tester.ensureSemantics();
      final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
      await tester.runAsync(() => seedLabels(db, songIds));
      await tester.pumpWidget(
        pageApp(
          db,
          const SearchPage(),
          overrides: [searchOnTestThread, searchFactsOnTestThread],
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settle(tester);
      _expectSmallTopBar(tester, 'Search');
      // 12 under the bar (design `#v-search .search-top` padding-top).
      expect(tester.getTopLeft(find.byType(TextField)).dy, _topBarBottom(tester) + 12);
      await expectAccessibleTapTargets(tester);

      tester.view.physicalSize = Size(824, 440 + 200 * variant.textScale); // Shorter than what Search shows.
      await settle(tester);
      final browseByBefore = tester.getTopLeft(find.text('Browse by')).dy;
      await tester.drag(find.text('Browse by'), const Offset(0, -200));
      await _settleScroll(tester);
      expect(
        tester.getTopLeft(find.byType(TextField)).dy,
        _topBarBottom(tester) + 12,
        reason: 'the field stays under the bar',
      );
      expect(
        tester.getTopLeft(find.text('Browse by')).dy,
        lessThan(browseByBefore),
        reason: 'the rest scrolled',
      );
      expect(tester.takeException(), isNull);
      handle.dispose();
      await closeDatabase(tester, db);
    });
  }

  testWidgets('a pushed view keeps its large title and a 20 dp bar title', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(themedApp(const SizedBox()));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const TabPageScaffold(
          title: 'Night Market',
          slivers: [SliverToBoxAdapter(child: LargePageTitle('Night Market'))],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LargePageTitle), findsOneWidget);
    expect(tester.widget<Text>(_inTopBar(find.text('Night Market'))).style?.fontSize, 20);
    expect(_inTopBar(find.byTooltip('Back')), findsOneWidget);
  });

  testWidgets('a pushed page without a large title shows its title in the bar from the start', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(themedApp(const SizedBox()));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const TabPageScaffold(
          title: 'Sound mix',
          hasLargeTitle: false,
          slivers: [SliverToBoxAdapter(child: SizedBox(height: 2000))],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LargePageTitle), findsNothing);
    final title = _inTopBar(find.text('Sound mix'));
    expect(tester.widget<Text>(title).style?.fontSize, 20);
    expect(
      find.ancestor(of: title, matching: find.byType(AnimatedOpacity)),
      findsNothing,
      reason: 'the title does not wait for a scroll to fade in',
    );
    expect(find.bySemanticsLabel('Sound mix'), findsOneWidget);
    expect(_inTopBar(find.byTooltip('Back')), findsOneWidget);
  });
}
