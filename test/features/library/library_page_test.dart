import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/soft_buttons.dart';
import 'package:music_player/core/shuffle/shuffle_split_button.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/data/logic/song_facts.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/library/library_tabs_row.dart';
import 'package:music_player/shared/song_lists/active_filter_chips.dart';
import 'package:music_player/features/library/library_seams.dart';
import 'package:music_player/features/library/library_groups.dart';
import 'package:music_player/features/library/song_list_page.dart';
import 'package:music_player/data/logic/song_sort.dart';
import 'package:music_player/features/library/songs_tab_view_model.dart';
import 'package:music_player/features/styles/styles_tab.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_menu/song_actions.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

void main() {
  late AppDatabase db;

  setUpAll(loadAppFonts);
  setUp(() => db = inMemoryDatabase());
  tearDown(() => db.close());

  Future<List<int>> seedLibrary() async {
    final ids = await seedSongs(db, [
      scannedSong(1, title: 'Paper Lanterns', artist: 'Made-up Band', album: 'Night Market'),
      scannedSong(2, title: 'Blue Static', artist: 'Made-up Band', album: 'Night Market'),
      scannedSong(3, title: 'Quiet Harbour', artist: '', album: ''),
    ]);
    final random = Random(1);
    await seedAnalysis(db, ids[0], embedding: axisEmbedding(0, random));
    await seedAnalysis(
      db,
      ids[1],
      embedding: axisEmbedding(0, random),
      styles: const [('Electronic---Ambient', 0.5)],
    );
    return ids;
  }

  Widget app({required Brightness brightness, double textScale = 1, LibrarySongActions? actions}) =>
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
          if (actions != null) librarySongActionsProvider.overrideWithValue(actions),
        ],
        child: themedApp(
          const LibraryPage(stylesTab: StylesTabSliver()),
          brightness: brightness,
          textScale: textScale,
        ),
      );

  /// Lets drift streams and background isolates finish, then settles frames. An isolate that reads
  /// the test's own database needs a frame for each of its queries.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump(const Duration(milliseconds: 1));
    }
  }

  for (final variant in themeVariants) {
    testWidgets('Songs tab lists songs and plays the tapped one (${variant.name})', (tester) async {
      usePhoneWindow(tester);
      await tester.runAsync(seedLibrary);
      final played = <(List<int>, int)>[];
      await tester.pumpWidget(
        app(
          brightness: variant.brightness,
          textScale: variant.textScale,
          actions: LibrarySongActions(
            playSongs: (ids, {startIndex = 0, shuffle = false, listName, source, listKey}) =>
                played.add((ids, startIndex)),
          ),
        ),
      );
      await settle(tester);

      expect(find.text('3 songs'), findsOneWidget);
      expect(find.text('Styles'), findsOneWidget);
      await tester.tap(find.text('Paper Lanterns'));
      // Title order: Blue Static, Paper Lanterns, Quiet Harbour.
      expect(played.single.$2, 1);
      await expectAccessibleTapTargets(tester);
    });
  }

  for (final textScale in [1.0, 1.3]) {
    testWidgets('all five tabs show whole at text size $textScale (R2-G04)', (tester) async {
      useS23Window(tester);
      await tester.runAsync(seedLibrary);
      await tester.pumpWidget(app(brightness: Brightness.light, textScale: textScale));
      await settle(tester);

      final screenWidth = tester.view.physicalSize.width / tester.view.devicePixelRatio;
      for (final name in ['Songs', 'Albums', 'Artists', 'Folders', 'Styles']) {
        final tab = find.widgetWithText(InkWell, name);
        final rect = tester.getRect(tab);
        expect(rect.left, greaterThanOrEqualTo(0), reason: '$name starts on screen');
        expect(rect.right, lessThanOrEqualTo(screenWidth), reason: '$name ends on screen');
        expectTextWhole(tester, find.text(name), within: tab);
      }
      await expectAccessibleTapTargets(tester);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('at 200% text the tabs keep a gap and the row scrolls ($brightness)', (
      tester,
    ) async {
      useS23Window(tester);
      await tester.runAsync(seedLibrary);
      await tester.pumpWidget(app(brightness: brightness, textScale: largeTextScale));
      await settle(tester);

      const names = ['Songs', 'Albums', 'Artists', 'Folders'];
      for (final (index, name) in names.indexed) {
        expectTextWhole(tester, find.text(name), within: find.widgetWithText(InkWell, name));
        if (index == 0) continue;
        final gap =
            tester.getRect(find.text(name)).left -
            tester.getRect(find.text(names[index - 1])).right;
        // The design's 16 each side of a name (tonal-app.css), not the squeezed 4.
        expect(gap, greaterThanOrEqualTo(32), reason: 'space before $name');
      }
      // The picked tab's drop starts on screen, with room before its name.
      final songs = tester.getRect(find.widgetWithText(InkWell, 'Songs'));
      expect(songs.left, greaterThanOrEqualTo(0));
      expect(tester.getRect(find.text('Songs')).left - songs.left, greaterThanOrEqualTo(16));
      await expectAccessibleTapTargets(tester);
    });
  }

  int shownTabIndex(WidgetTester tester) =>
      tester.widget<LibraryTabsRow>(find.byType(LibraryTabsRow)).pickedIndex;

  testWidgets('a tab request made before the page shows opens that tab, then clears', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.runAsync(seedLibrary);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
        playerServiceProvider.overrideWithValue(FakePlayerService()),
      ],
    );
    addTearDown(container.dispose);
    container.read(libraryTabRequestProvider.notifier).request(LibraryTab.folders);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(const LibraryPage(stylesTab: StylesTabSliver())),
      ),
    );
    await settle(tester);

    expect(container.read(libraryTabRequestProvider), isNull);
    expect(shownTabIndex(tester), LibraryTab.folders.index);
  });

  testWidgets('a tab request made while the page shows switches to that tab', (tester) async {
    usePhoneWindow(tester);
    await tester.runAsync(seedLibrary);
    await tester.pumpWidget(app(brightness: Brightness.light));
    await settle(tester);
    expect(shownTabIndex(tester), LibraryTab.songs.index);

    final container = ProviderScope.containerOf(tester.element(find.byType(LibraryPage)));
    container.read(libraryTabRequestProvider.notifier).request(LibraryTab.folders);
    await settle(tester);

    expect(shownTabIndex(tester), LibraryTab.folders.index);
    expect(container.read(libraryTabRequestProvider), isNull);
  });

  testWidgets('the filters that are on wrap; "Clear all" keeps the side margin (R2-G05)', (
    tester,
  ) async {
    useS23Window(tester);
    await tester.runAsync(seedLibrary);
    await tester.pumpWidget(app(brightness: Brightness.light, textScale: 1.3));
    await settle(tester);
    final container = ProviderScope.containerOf(tester.element(find.byType(LibraryPage)));
    container.read(songFilterProvider.notifier)
      ..toggleStyle('Electronic---Ambient')
      ..toggleLanguage('ko')
      ..toggleMood(SongMood.relaxed)
      ..toggleMood(SongMood.aggressive);
    await settle(tester);

    final screenWidth = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    final clearAll = find.widgetWithText(ClearFiltersButton, 'Clear all');
    expect(tester.getRect(clearAll).right, lessThanOrEqualTo(screenWidth - AppSpacing.listSide));
    expect(find.byType(ActiveFilterChip), findsNWidgets(4));
    for (final chip in tester.widgetList<ActiveFilterChip>(find.byType(ActiveFilterChip))) {
      final rect = tester.getRect(find.byWidget(chip));
      expect(rect.right, lessThanOrEqualTo(screenWidth - AppSpacing.listSide));
    }
  });

  for (final (name, physical) in [
    ('portrait', const Size(1080, 2340)),
    ('landscape', const Size(2340, 1080)),
  ]) {
    testWidgets('Sort, Filter, a filter chip and Clear all sit side by side ($name, A02/A03)', (
      tester,
    ) async {
      usePhoneWindow(tester, size: physical / 2.625, pixelRatio: 2.625);
      await tester.runAsync(seedLibrary);
      await tester.pumpWidget(app(brightness: Brightness.light));
      await settle(tester);

      final sort = tester.getRect(find.byType(SoftSortButton));
      final filterButton = find.byType(SoftFilterButton);
      final filter = tester.getRect(filterButton);
      final shuffle = tester.getRect(find.byType(ShuffleSplitButton));
      expect(sort.left, AppSpacing.listSide, reason: 'Sort starts at the side margin');
      expect(sort.height, 48);
      expect(filter.height, 48);
      expect(filter.top, sort.top, reason: 'Filter is on the same row as Sort');
      expect(filter.left, sort.right + 6);
      expect(shuffle.left, filter.right, reason: 'its touch area holds the gap');

      final container = ProviderScope.containerOf(tester.element(find.byType(LibraryPage)));
      container.read(songFilterProvider.notifier).toggleStyle('Electronic---Ambient');
      await settle(tester);
      final chip = tester.getRect(find.byType(ActiveFilterChip));
      final clearAll = tester.getRect(find.byType(ClearFiltersButton));
      expect(chip.left, AppSpacing.listSide);
      expect(chip.width, lessThan(200), reason: 'the chip is as wide as its label');
      expect(clearAll.top, chip.top, reason: 'Clear all follows the chip on its row');
      // The count badge is the design's 20 dp circle, not the button's full height.
      final badge = find.descendant(of: filterButton, matching: find.text('1'));
      final badgeBox = find.ancestor(of: badge, matching: find.byType(Container)).first;
      expect(tester.getSize(badgeBox), const Size(20, 20));
    });
  }

  testWidgets('Sort sheet: 64 dp rows, so Order and its switch show without scrolling (A07)', (
    tester,
  ) async {
    useS23Window(tester);
    await tester.runAsync(seedLibrary);
    await tester.pumpWidget(app(brightness: Brightness.light));
    await settle(tester);
    await tester.tap(find.byType(SoftSortButton));
    await tester.pumpAndSettle();

    final titleRow = find.ancestor(
      of: find.text('The song name'),
      matching: find.byType(OptionRadioRow<SongSortKey>),
    );
    expect(tester.getSize(titleRow).height, 64);
    final screenHeight = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final order = find.byType(GlassChoice<SortDirection>);
    expect(tester.getRect(order).bottom, lessThan(tester.getRect(find.text('Done')).top));
    expect(tester.getRect(order).bottom, lessThan(screenHeight));
  });

  testWidgets('the Styles tab is hidden when AI is off', (tester) async {
    usePhoneWindow(tester);
    await tester.runAsync(seedLibrary);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
          aiEnabledProvider.overrideWithValue(false),
        ],
        child: themedApp(const LibraryPage(stylesTab: StylesTabSliver())),
      ),
    );
    await settle(tester);
    expect(find.text('Styles'), findsNothing);
    expect(find.text('3 songs'), findsOneWidget);
  });

  for (final variant in themeVariants) {
    testWidgets('Rating is the one filter without AI features (${variant.name})', (tester) async {
      usePhoneWindow(tester);
      final ids = (await tester.runAsync(seedLibrary))!;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
            playerServiceProvider.overrideWithValue(FakePlayerService()),
            aiEnabledProvider.overrideWithValue(false),
          ],
          child: themedApp(
            const LibraryPage(stylesTab: StylesTabSliver()),
            brightness: variant.brightness,
            textScale: variant.textScale,
          ),
        ),
      );
      await settle(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(LibraryPage)));
      final ratings = container.read(favouritesRepositoryProvider);
      // A tag pick from before AI features went off does not count or hide songs.
      container.read(songFilterProvider.notifier).toggleMood(SongMood.sad);
      await settle(tester);
      expect(find.byType(ActiveFilterChip), findsNothing);
      expect(find.text('3 songs'), findsOneWidget);

      await tester.tap(find.text('Filter'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('No rated songs here yet. Give a song stars in Song info.'), findsOneWidget);
      expect(find.text('Style'), findsNothing);

      // One write at a time: the screen's queries only finish when the test pumps, and a second
      // write would wait for them for ever.
      await tester.runAsync(() => ratings.setRating(ids[0], 5));
      await settle(tester);
      await tester.runAsync(() => ratings.setRating(ids[2], 3));
      await settle(tester);
      expect(find.text('Any rating'), findsOneWidget);
      await tester.tap(find.byTooltip('3 stars or more'));
      await tester.pump();
      expect(find.text('3 stars or more · 2 songs', findRichText: true), findsOneWidget);
      await tester.tap(find.byTooltip('4 stars or more'));
      await tester.pump();
      expect(find.text('4 stars or more · 1 song', findRichText: true), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      await tester.tap(find.text('Show 1 song'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));

      expect(find.widgetWithText(ActiveFilterChip, '4 stars or more'), findsOneWidget);
      expect(find.text('Paper Lanterns'), findsOneWidget);
      expect(find.text('Quiet Harbour'), findsNothing);
      // New stars change the filtered list at once.
      await tester.runAsync(() => ratings.setRating(ids[2], 4));
      await settle(tester);
      expect(find.text('Quiet Harbour'), findsOneWidget);
    });
  }

  // Shuffle covers the list the user is in (user decision 2026-12-05): the Songs tab with no
  // filter is the whole library; an album, artist or folder page is its own list.
  group('Shuffle buttons pass the list they are on', () {
    // One line per call: song ids, list name, whole library?, sheet first?
    late List<String> shuffled;

    LibrarySongActions recordingActions() => LibrarySongActions(
      shuffleSongs:
          (
            context,
            ids, {
            String? listName,
            bool isWholeLibrary = false,
            bool withOptions = false,
            ListSource? source,
            int? listId,
            String? listKey,
          }) async => shuffled.add('$ids $listName whole:$isWholeLibrary options:$withOptions'),
      playSongs: (ids, {startIndex = 0, listName, source, listKey}) =>
          shuffled.add('play $ids from $startIndex in $listName'),
    );

    setUp(() => shuffled = []);

    testWidgets('Songs tab: a tap shuffles the whole library, ▾ asks first', (tester) async {
      usePhoneWindow(tester);
      final ids = (await tester.runAsync(seedLibrary))!;
      await tester.pumpWidget(app(brightness: Brightness.light, actions: recordingActions()));
      await settle(tester);
      await tester.tap(find.bySemanticsLabel('Shuffle'));
      await tester.tap(find.bySemanticsLabel('More ways to shuffle'));
      expect(shuffled, [
        '${[ids[1], ids[0], ids[2]]} null whole:true options:false',
        '${[ids[1], ids[0], ids[2]]} null whole:true options:true',
      ]);
    });

    testWidgets('an album page shuffles only its songs, named by the album', (tester) async {
      usePhoneWindow(tester);
      final ids = (await tester.runAsync(seedLibrary))!;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
            playerServiceProvider.overrideWithValue(FakePlayerService()),
            librarySongActionsProvider.overrideWithValue(recordingActions()),
            songActionsProvider.overrideWithValue(SongActions(editTags: (_, _, {listName}) {})),
          ],
          child: themedApp(
            SongListPage(
              title: 'Night Market',
              group: SongGroup(name: 'Night Market', songIds: [ids[1], ids[0]]),
              kind: SongListKind.album,
            ),
          ),
        ),
      );
      await settle(tester);
      // The count has its own line, under the title and above the buttons.
      final count = tester.getRect(find.text('2 songs'));
      expect(
        count.top,
        greaterThanOrEqualTo(tester.getRect(find.text('Night Market').last).bottom),
      );
      expect(count.bottom, lessThan(tester.getRect(find.text('Play')).top));
      // Edit tags, then Shuffle, then a small Play at the end, as in the design (user decision
      // 2026-12-06).
      final playX = tester.getCenter(find.text('Play')).dx;
      final shuffleX = tester.getCenter(find.bySemanticsLabel('Shuffle')).dx;
      expect(tester.getCenter(find.text('Edit tags')).dx, lessThan(shuffleX));
      expect(shuffleX, lessThan(playX));
      await tester.tap(find.bySemanticsLabel('Shuffle'));
      await tester.longPress(find.bySemanticsLabel('Shuffle'));
      expect(shuffled, [
        '${[ids[1], ids[0]]} Night Market whole:false options:false',
        '${[ids[1], ids[0]]} Night Market whole:false options:true',
      ]);

      // "Playing from" names the album, not the Library.
      shuffled.clear();
      await tester.tap(find.text('Play'));
      expect(shuffled, [
        'play ${[ids[1], ids[0]]} from 0 in Night Market',
      ]);
      await expectAccessibleTapTargets(tester);
    });
  });
}
