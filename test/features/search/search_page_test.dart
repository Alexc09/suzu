import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/features/search/search_blocks.dart';
import 'package:music_player/features/search/search_view_model.dart';
import 'package:music_player/features/search/search_actions.dart';
import 'package:music_player/features/search/search_engine.dart';
import 'package:music_player/features/search/search_lyrics_source.dart';
import 'package:music_player/features/search/search_page.dart';
import 'package:music_player/features/search/search_widgets.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/song_file/song_file_menu.dart';
import 'package:music_player/core/song_file/song_file_seam.dart';
import 'package:music_player/core/widgets/playing_indicator.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models/queue_item.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_menu/song_actions.dart';

import '../../core/double_tap.dart';
import '../../core/ui_test_kit.dart';
import '../delete_test_kit.dart';
import '../playlists/playlist_test_kit.dart';
import '../../data/test_kit.dart';
import 'search_test_kit.dart';

/// The results list (the filter chips scroll sideways too).
final _results = find.byType(Scrollable).first;

void main() {
  setUpAll(loadAppFonts);

  for (final variant in themeVariants) {
    testWidgets('Search before typing, results, typo line, lyrics, no results (${variant.name})', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
      await tester.runAsync(() => seedLabels(db, songIds));
      final lyricPlays = <(int, int?)>[];
      await tester.pumpWidget(
        pageApp(
          db,
          const SearchPage(),
          overrides: [
            searchOnTestThread,
            searchFactsOnTestThread,
            searchLyricsSourceProvider.overrideWithValue(
              FixedSearchLyrics([
                SearchLyricLine(songId: songIds[0], text: 'Lanterns on the water', startMs: 40000),
              ]),
            ),
            searchActionsProvider.overrideWithValue(
              SearchActions(
                onPlayFromLyricLine: (songId, startMs) => lyricPlays.add((songId, startMs)),
              ),
            ),
          ],
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settle(tester);
      expect(find.text('Recent searches'), findsOneWidget);
      expect(find.text('Browse by'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget, reason: 'a filter button');
      expect(find.text('Japanese'), findsNothing, reason: 'too few songs for Browse by');
      expect(find.text('AI guesses'), findsNothing, reason: 'the design has no such tag');
      await expectAccessibleTapTargets(tester);

      expect(find.text('Songs, artists, albums, lyrics'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'lantern');
      await settle(tester);
      expect(find.text('Songs'), findsOneWidget);
      expect(find.text('Albums'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Lyrics'), 100, scrollable: _results);
      expect(find.text('Searching lyrics…'), findsOneWidget);
      await settle(tester);
      expect(find.text('Searching lyrics…'), findsNothing);
      final line = find.text('“Lanterns on the water”', findRichText: true);
      await tester.scrollUntilVisible(line, 100, scrollable: _results);
      expect(find.text('Paper Lanterns · 0:40', findRichText: true), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      await tester.tap(line);
      expect(lyricPlays.single, (songIds[0], 40000));

      await tester.enterText(find.byType(TextField), 'lantrens');
      await settle(tester);
      await tester.scrollUntilVisible(
        find.text('Showing results for lanterns', findRichText: true),
        -100,
        scrollable: _results,
      );
      expect(find.text('Showing results for lanterns', findRichText: true), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'zzzz');
      await settle(tester);
      expect(find.text('No results for “zzzz”'), findsOneWidget);
      await settle(tester);
      await tester.scrollUntilVisible(
        find.text('No lyrics on this phone match'),
        100,
        scrollable: _results,
      );
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);
      await closeDatabase(tester, db);
    });
  }

  testWidgets('the screen reader hears songs as buttons and headings alone', (tester) async {
    final semantics = tester.ensureSemantics();
    usePhoneWindow(tester);
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    addTearDown(() => closeDatabase(tester, db));
    await tester.runAsync(() => seedLabels(db, songIds));
    await tester.pumpWidget(
      pageApp(db, const SearchPage(), overrides: [searchOnTestThread, searchFactsOnTestThread]),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    for (final heading in ['Recent searches', 'Browse by', 'Styles']) {
      final part = tester.getSemantics(find.text(heading).last);
      expect(part, isSemantics(label: heading, isHeader: true));
    }
    await tester.enterText(find.byType(TextField), 'lantern');
    await settle(tester);
    final rows = find.byWidgetPredicate((w) => w is SearchResultRow && w.onTap != null);
    expect(rows, findsWidgets);
    for (final row in rows.evaluate()) {
      final title = find.descendant(
        of: find.byElementPredicate((element) => element == row),
        matching: find.byType(RichText),
      );
      expect(tester.getSemantics(title.first), isSemantics(isButton: true, hasTapAction: true));
    }
    semantics.dispose();
  });

  testWidgets('a library without songs says so, not "check the spelling"', (tester) async {
    usePhoneWindow(tester);
    final db = inMemoryDatabase();
    addTearDown(() => closeDatabase(tester, db));
    await tester.pumpWidget(
      pageApp(db, const SearchPage(), overrides: [searchOnTestThread, searchFactsOnTestThread]),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'lantern');
    await settle(tester);
    expect(find.text('No music found on this phone'), findsOneWidget);
    expect(find.text('Choose music folder'), findsOneWidget);
    expect(find.textContaining('No results for'), findsNothing);
    expect(find.text('Lyrics'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final (name, isAnalysed, says) in [
    ('no song has labels', false, 'Labels show here once your songs are analysed.'),
    (
      'songs have labels, none of them an instrument',
      true,
      'Only labels your songs have are listed.',
    ),
  ]) {
    testWidgets('the list of the Instruments filter, $name', (tester) async {
      usePhoneWindow(tester);
      final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
      addTearDown(() => closeDatabase(tester, db));
      if (isAnalysed) await tester.runAsync(() => seedLabels(db, songIds));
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
      await settle(tester);
      await tester.ensureVisible(find.text('Instruments'));
      await tester.tap(find.text('Instruments'));
      await settle(tester);
      expect(find.text(says), findsOneWidget);
    });
  }

  testWidgets('an empty playlist reads "No songs yet", as on the Playlists tab (R1-D12)', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final (db, _) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    addTearDown(() => closeDatabase(tester, db));
    await tester.runAsync(() => db.playlistQueries.insertPlaylist('Empty Shelf', DateTime(2026)));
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
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'shelf');
    await settle(tester);
    expect(find.text('Playlist · No songs yet'), findsOneWidget);
    expect(find.text('0 songs'), findsNothing);
  });

  testWidgets('a song tagged "Unknown Artist" shows "Unknown artist", as on Library (R2-F09)', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final (db, _) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    addTearDown(() => closeDatabase(tester, db));
    await tester.runAsync(
      () => seedSongs(db, [
        scannedSong(901, title: 'Quiet Harbour', artist: 'Unknown Artist'),
        scannedSong(902, title: 'Quiet Meadow', artist: '<unknown>'),
      ]),
    );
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
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'quiet');
    await settle(tester);
    expect(find.text('Unknown artist', findRichText: true), findsNWidgets(2));
    expect(find.text('Unknown Artist', findRichText: true), findsNothing);
    expect(find.text('<unknown>', findRichText: true), findsNothing);
  });

  testWidgets('what comes for another search starts at the top of the page', (tester) async {
    usePhoneWindow(tester, size: const Size(360, 420));
    final (db, _) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    addTearDown(() => closeDatabase(tester, db));
    await tester.runAsync(
      () => seedSongs(db, [
        for (var i = 0; i < 12; i++)
          scannedSong(900 + i, title: 'Quiet Harbour $i', artist: 'Quiet Band $i'),
      ]),
    );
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
    await settle(tester);
    final viewModel = ProviderScope.containerOf(
      tester.element(find.byType(SearchPage)),
    ).read(searchViewModelProvider('Favourites').notifier);
    for (final query in ['glass', 'river', 'paper', 'lamp', 'stone', 'cloud', 'quiet']) {
      viewModel
        ..setQuery(query)
        ..rememberQuery();
    }
    viewModel.setQuery('');
    await settle(tester);
    final scroll = tester
        .state<ScrollableState>(
          find
              .descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable))
              .first,
        )
        .position;

    Future<void> scrollDown() async {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -120));
      await settle(tester);
      expect(scroll.pixels, greaterThan(60));
    }

    await scrollDown();
    await tester.tap(find.textContaining(RegExp('glass|river|paper|lamp')).hitTestable().first);
    await settle(tester);
    expect(scroll.pixels, 0, reason: 'a recent search');

    await tester.enterText(find.byType(TextField), 'quiet');
    await settle(tester);
    await scrollDown();
    await tester.enterText(find.byType(TextField), 'quiet h');
    await settle(tester);
    expect(scroll.pixels, 0, reason: 'another letter');

    await scrollDown();
    await tester.enterText(find.byType(TextField), '');
    await settle(tester);
    expect(scroll.pixels, 0, reason: 'back to the recent searches');
  });

  Future<List<int>> showBlocks(
    WidgetTester tester, {
    List<dynamic> overrides = const [],
    TextScaler? unused,
  }) async {
    usePhoneWindow(tester);
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    addTearDown(() => closeDatabase(tester, db));
    await tester.runAsync(() => seedLabels(db, songIds));
    await tester.pumpWidget(
      pageApp(
        db,
        const SearchPage(),
        overrides: [
          searchOnTestThread,
          searchFactsOnTestThread,
          searchLyricsSourceProvider.overrideWithValue(const FixedSearchLyrics([])),
          ...overrides,
        ],
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    return songIds;
  }

  testWidgets('filter buttons: own list, count, sentence, and/or, no results, Clear all', (
    tester,
  ) async {
    await showBlocks(tester);
    expect(find.text('Vocals'), findsNothing, reason: 'no quick chips');
    await tester.tap(find.bySemanticsLabel('Voice'));
    await settle(tester);
    expect(find.text('Tap to add. Tap a picked one to take it out.'), findsOneWidget);
    expect(find.text('Instrumental'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Baroque'), findsNothing, reason: 'only voices');
    expect(find.text('Done'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget, reason: 'two voices need no field');
    await tester.tap(find.text('Vocals'));
    await settle(tester);
    await tester.tap(find.text('Show 4 songs'));
    await settle(tester);
    expect(find.text('Songs with vocals ·\u00A04\u00A0songs', findRichText: true), findsOneWidget);
    expect(find.bySemanticsLabel('Voice, 1 picked'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Style'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Find a style'), 'zz');
    await settle(tester);
    expect(find.text('No label starts with “zz”'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Find a style'), 'baro');
    await settle(tester);
    await tester.tap(find.widgetWithText(FilterChip, 'Baroque'));
    await settle(tester);
    expect(find.text('Show 0 songs'), findsOneWidget, reason: 'vocals and Baroque');
    await tester.tap(find.text('Show 0 songs'));
    await settle(tester);

    expect(find.text('No songs match Vocals and Baroque'), findsOneWidget);
    expect(find.text('Remove a block above, or join them with “or”.'), findsOneWidget);
    await tester.tap(find.text('Switch to or'));
    await settle(tester);
    expect(
      find.text('Songs with vocals or Baroque ·\u00A05\u00A0songs', findRichText: true),
      findsOneWidget,
    );
    await expectAccessibleTapTargets(tester);
    await tester.tap(find.text('Clear all').first);
    await settle(tester);
    expect(find.text('Recent searches'), findsOneWidget);
  });

  testWidgets('"Add to search:" turns a typed label into a block and clears the text', (
    tester,
  ) async {
    await showBlocks(tester);
    await tester.enterText(find.byType(TextField), 'k-p');
    await settle(tester);
    expect(find.text('Add to search:'), findsOneWidget);
    expect(find.text('Styles and languages'), findsNothing, reason: 'replaced by suggestions');
    await tester.tap(find.bySemanticsLabel('Add K-pop, style, 3 songs, to the search'));
    await settle(tester);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(
      find.text('Songs that are K-pop ·\u00A03\u00A0songs', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('a Browse by chip adds a block; the row is hidden with AI off', (tester) async {
    await showBlocks(tester);
    await tester.tap(find.bySemanticsLabel('K-pop, 3 songs'));
    await settle(tester);
    expect(
      find.text('Songs that are K-pop ·\u00A03\u00A0songs', findRichText: true),
      findsOneWidget,
    );
  });

  group('a double tap plays no song that comes under the finger:', () {
    late List<List<int>> played;

    Future<void> open(WidgetTester tester) async {
      played = [];
      await showBlocks(
        tester,
        overrides: [
          searchActionsProvider.overrideWithValue(
            SearchActions(
              onPlaySongs: (songIds, {startIndex = 0, listName}) => played.add(songIds),
            ),
          ),
        ],
      );
    }

    SearchViewModel viewModel(WidgetTester tester) => ProviderScope.containerOf(
      tester.element(find.byType(SearchPage)),
    ).read(searchViewModelProvider('Favourites').notifier);
    SearchState state(WidgetTester tester) => ProviderScope.containerOf(
      tester.element(find.byType(SearchPage)),
    ).read(searchViewModelProvider('Favourites'));

    testWidgets('a Browse by chip', (tester) async {
      await open(tester);
      await doubleTap(tester, find.bySemanticsLabel('K-pop, 3 songs'));
      await settle(tester);
      expect(state(tester).blocks, hasLength(1));
      expect(played, isEmpty);
    });

    for (final isRemove in [false, true]) {
      testWidgets(isRemove ? '× takes out one recent search' : 'a recent search', (tester) async {
        await open(tester);
        for (final query in ['glass', 'river', 'paper']) {
          viewModel(tester)
            ..setQuery(query)
            ..rememberQuery();
        }
        viewModel(tester).setQuery('');
        await settle(tester);
        final recent = state(tester).recent;
        expect(recent, hasLength(3));
        if (isRemove) {
          await doubleTap(tester, find.byTooltip('Remove ${recent.first} from recent searches'));
        } else {
          await doubleTap(tester, find.text(recent.first));
        }
        await settle(tester);
        if (isRemove) {
          expect(state(tester).recent, recent.sublist(1));
        } else {
          expect(state(tester).query, recent.first);
        }
        expect(played, isEmpty);
      });
    }

    testWidgets('× on a block takes out one block', (tester) async {
      await open(tester);
      for (final label in ['K-pop', 'Baroque']) {
        viewModel(tester).addBlock(SearchBlockKey(SearchBlockKind.style, label));
      }
      await settle(tester);
      expect(state(tester).blocks, hasLength(2));
      await doubleTap(tester, find.bySemanticsLabel(RegExp('^Remove K-pop')));
      await settle(tester);
      expect(state(tester).blocks, hasLength(1));
    });
  });

  testWidgets('with AI off there are no filter buttons or Browse by', (tester) async {
    await showBlocks(tester, overrides: [aiEnabledProvider.overrideWithValue(false)]);
    expect(find.text('Voice'), findsNothing);
    expect(find.text('Browse by'), findsNothing);
  });

  testWidgets('the song that plays shows the playing bars instead of its length', (tester) async {
    final player = FakePlayerService();
    final songIds = await showBlocks(
      tester,
      overrides: [playerServiceProvider.overrideWithValue(player)],
    );
    await tester.runAsync(
      () => player.setQueue([
        QueueItem(
          songId: songIds[1],
          mediaStoreId: 1,
          uri: 'made-up',
          title: 'Glass River',
          artist: 'Made-Up Band',
          album: 'Night Market',
          durationMs: 1000,
        ),
      ]),
    );
    await tester.enterText(find.byType(TextField), 'glass');
    await settle(tester);
    expect(find.byType(PlayingIndicator), findsOneWidget);
  });

  group('a song result\'s ⋮', () {
    Future<List<int>> showSearch(
      WidgetTester tester,
      SongActions actions,
      DeleteRecorder deletes, {
      OpenSongFile? openSongFile,
    }) async {
      usePhoneWindow(tester);
      final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
      addTearDown(() => closeDatabase(tester, db));
      await tester.pumpWidget(
        pageApp(
          db,
          const SearchPage(),
          overrides: [
            searchOnTestThread,
            searchFactsOnTestThread,
            searchLyricsSourceProvider.overrideWithValue(const FixedSearchLyrics([])),
            songActionsProvider.overrideWithValue(actions),
            deletes.override,
            if (openSongFile != null) songFileMenuProvider.overrideWithValue(openSongFile),
          ],
        ),
      );
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'glass');
      await settle(tester);
      return songIds;
    }

    Future<void> pick(WidgetTester tester, String label) async {
      await tester.tap(find.byTooltip('More for Glass River'));
      await settle(tester);
      await tester.tap(find.text(label));
      await settle(tester);
    }

    testWidgets('Save as a song file… comes after Trim song, for that song', (tester) async {
      final opened = <int>[];
      final songIds = await showSearch(
        tester,
        SongActions(trimSong: (_, _) {}),
        DeleteRecorder(),
        openSongFile: (_, songId) => opened.add(songId),
      );
      await tester.tap(find.byTooltip('More for Glass River'));
      await settle(tester);
      expect(openMenuLabels(), ['Trim song', 'Save as a song file…', 'Delete from phone']);
      await tester.tap(find.text('Save as a song file…'));
      await settle(tester);
      expect(opened, [songIds[1]]);
    });

    testWidgets('lists the song menu and runs each item on the song', (tester) async {
      final calls = <String>[];
      final deletes = DeleteRecorder();
      final songIds = await showSearch(
        tester,
        SongActions(
          playNext: (ids) => calls.add('play next $ids'),
          addToEndOfQueue: (ids) => calls.add('add to end $ids'),
          addToPlaylist: (context, ids) => calls.add('add to playlist $ids'),
          openAlbum: (context, album) => calls.add('album $album'),
          openArtist: (context, artist) => calls.add('artist $artist'),
          editTags: (context, ids, {listName}) => calls.add('edit tags $ids'),
        ),
        deletes,
      );
      await expectAccessibleTapTargets(tester);
      await tester.tap(find.byTooltip('More for Glass River'));
      await settle(tester);
      // The Library song menu's items, in its order (review R2-F08).
      const items = [
        'Play next',
        'Add to end of queue',
        'Add to playlist…',
        'Go to album',
        'Go to artist',
        'Edit tags',
      ];
      expect(openMenuLabels(), [...items, 'Delete from phone']);
      await tester.tapAt(Offset.zero); // Closes the menu.
      await settle(tester);

      for (final label in items) {
        await pick(tester, label);
      }
      await pick(tester, 'Delete from phone');
      final glassRiver = [songIds[1]];
      expect(calls, [
        'play next $glassRiver',
        'add to end $glassRiver',
        'add to playlist $glassRiver',
        'album Night Market',
        'artist Made-Up Band',
        'edit tags $glassRiver',
      ]);
      expect(deletes.calls, ['$glassRiver place:none']);
    });

    testWidgets('no Go to album or Go to artist for a song without them', (tester) async {
      await showSearch(
        tester,
        SongActions(openAlbum: (context, album) {}, openArtist: (context, artist) {}),
        DeleteRecorder(),
      );
      await tester.enterText(find.byType(TextField), '夜の散歩');
      await settle(tester);
      await tester.tap(find.byTooltip('More for 夜の散歩'));
      await settle(tester);
      expect(openMenuLabels(), ['Delete from phone']);
      await tester.tapAt(Offset.zero);
      await settle(tester);
    });

    testWidgets('closing a sheet opened from the menu does not bring the keyboard back', (
      tester,
    ) async {
      // Review R2-F02: Add to playlist… opens a sheet; when it closes, the field stays without
      // focus, even though it had focus (keyboard hidden) when ⋮ was tapped.
      await showSearch(
        tester,
        SongActions(
          addToPlaylist: (context, ids) => showAppBottomSheet<void>(
            context: context,
            builder: (sheetContext) => TextButton(
              onPressed: () => Navigator.of(sheetContext).pop(),
              child: const Text('Made-up playlist'),
            ),
          ),
        ),
        DeleteRecorder(),
      );
      bool fieldHasFocus() =>
          tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;
      expect(fieldHasFocus(), isTrue);
      await pick(tester, 'Add to playlist…');
      await tester.tap(find.text('Made-up playlist'));
      await settle(tester);
      expect(find.text('Made-up playlist'), findsNothing);
      expect(fieldHasFocus(), isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('hides the items that are not wired; Delete from phone always shows', (
      tester,
    ) async {
      await showSearch(tester, const SongActions(), DeleteRecorder());
      await tester.tap(find.byTooltip('More for Glass River'));
      await settle(tester);
      expect(openMenuLabels(), ['Delete from phone']);
      await tester.tapAt(Offset.zero);
      await settle(tester);
    });
  });
}
