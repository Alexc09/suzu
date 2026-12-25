import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/selection/selection_action_bar.dart';
import 'package:music_player/app/selection/selection_top_bar.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/core/delete/delete_songs_seam.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/selection/selectable_song_list.dart';
import 'package:music_player/core/selection/song_selection.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/widgets/double_tap_guard.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/core/widgets/app_top_bar.dart';
import 'package:music_player/core/widgets/app_menu.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/playlists/remove_from_playlist.dart';

import '../core/double_tap.dart';
import '../core/ui_test_kit.dart';
import '../data/test_kit.dart' show markMissing;
import '../features/player_bar/player_test_kit.dart';

/// Selection mode's bars in the shell (design tonal-select.js): the contextual top bar, the
/// action bar in place of the mini player and nav bar, and every way of leaving.

const _songCount = 4;
const _miniPlayerText = 'Mini player stand-in';
const _pushedPageText = 'Pushed page';

/// One recorded call of the Delete seam.
typedef _DeleteCall = ({List<int> songIds, SongListPlace? place});

class _Shell {
  late PlayerHarness h;

  /// Every tab's list key; a playlist's key makes the tabs show a playlist page's list.
  Object? listKeyForAllTabs;
  final List<_DeleteCall> deletes = [];

  List<int> get songIds => h.songIds;
  SongSelectionState get selection => h.container.read(songSelectionProvider);
  GlobalKey<NavigatorState> get rootKey => h.container.read(rootNavigatorKeyProvider);

  Future<void> pump(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester);
    h = (await tester.runAsync(
      () => PlayerHarness.start(
        songCount: _songCount,
        overrides: [
          deleteSongsProvider.overrideWithValue((context, songIds, {place}) async {
            deletes.add((songIds: songIds, place: place));
          }),
        ],
      ),
    ))!;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(h.dispose);
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: MaterialApp(
          navigatorKey: rootKey,
          theme: buildAppTheme(AppThemeChoice.system, brightness),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, app) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: DoubleTapGuard(child: app!),
          ),
          home: AppShell(
            miniPlayer: const SizedBox(height: 64, child: Text(_miniPlayerText)),
            tabRouteBuilder: _tabRoute,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Every tab shows the made-up songs as one selectable list.
  Route<void> _tabRoute(
    RouteSettings settings, {
    required MainTab tab,
    required ScrollController rootScrollController,
  }) => MaterialPageRoute<void>(
    settings: settings,
    builder: (_) => _SongsPage(listKey: listKeyForAllTabs ?? ('test', tab.name), songIds: songIds),
  );

  /// Pushes a page with its own list on the current tab's navigator.
  Future<void> pushPageOnTab(WidgetTester tester) async {
    _tabNavigator(tester).push(
      MaterialPageRoute<void>(
        builder: (_) => _SongsPage(listKey: 'pushed', songIds: songIds, title: _pushedPageText),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Lets the database and the player's async work finish in real time.
  Future<void> settleAsync(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await pumpMessage(tester);
  }
}

class _SongsPage extends StatelessWidget {
  const _SongsPage({
    required this.listKey,
    required this.songIds,
    this.title,
    this.onTopTap,
    this.onPlay,
  });

  final Object listKey;
  final List<int> songIds;
  final String? title;

  /// A tap on the page's own top bar.
  final VoidCallback? onTopTap;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SelectableSongList(
      listKey: listKey,
      songIds: songIds,
      child: ListView(
        children: [
          // Room for the page's own top bar, which the selection bar covers.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTopTap,
            child: SizedBox(height: 120, child: title == null ? null : Text(title!)),
          ),
          for (final (i, id) in songIds.indexed)
            SongRow(
              songId: id,
              title: harnessTitles[i],
              artist: harnessArtists[i % harnessArtists.length],
              duration: const Duration(minutes: 3),
              cover: CoverArt(seedKey: '$id', title: harnessTitles[i]),
              onTap: onPlay,
            ),
        ],
      ),
    ),
  );
}

final _topBar = find.byType(SelectionTopBar);
final _actionBar = find.byType(SelectionActionBar);
final _nav = find.byType(AppBottomNav);

/// The row of the song at [index] in the page that shows (the other tabs and covered pages are
/// offstage).
Finder _row(int index) => find.text(harnessTitles[index]);

/// The navigator of the tab that shows.
NavigatorState _tabNavigator(WidgetTester tester) => tester.state<NavigatorState>(
  find.ancestor(of: _row(0), matching: find.byType(Navigator)).first,
);

Future<void> _longPress(WidgetTester tester, int index) async {
  await tester.longPress(_row(index));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Selection mode shows: both bars, no nav bar or mini player.
void _expectSelecting(WidgetTester tester, int count) {
  expect(find.descendant(of: _topBar, matching: find.text('$count selected')), findsOneWidget);
  expect(_actionBar, findsOneWidget);
  expect(_nav, findsNothing, reason: 'the action bar replaces the nav bar');
  expect(find.text(_miniPlayerText), findsNothing, reason: '…and the mini player');
}

/// Not selecting: no bars, the nav bar and mini player are back.
void _expectNotSelecting(_Shell shell) {
  expect(shell.selection.isActive, isFalse);
  expect(find.textContaining('selected'), findsNothing);
  expect(_actionBar, findsNothing);
  expect(_nav, findsOneWidget);
  expect(find.text(_miniPlayerText), findsOneWidget);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a long-press enters; taps tick and untick; unticking the last leaves', (
    tester,
  ) async {
    final shell = _Shell();
    await shell.pump(tester);
    _expectNotSelecting(shell);

    await _longPress(tester, 1);
    _expectSelecting(tester, 1);

    await _tap(tester, _row(3));
    _expectSelecting(tester, 2);
    await _tap(tester, _row(3));
    _expectSelecting(tester, 1);

    await _tap(tester, _row(1));
    _expectNotSelecting(shell);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Select all ticks the list and turns into Deselect all, which leaves', (
    tester,
  ) async {
    final shell = _Shell();
    await shell.pump(tester);
    final handle = tester.ensureSemantics();
    await _longPress(tester, 0);
    expect(find.bySemanticsLabel('Select all $_songCount songs in this list'), findsOneWidget);

    await _tap(tester, find.text('Select all'));
    _expectSelecting(tester, _songCount);
    expect(find.text('Select all'), findsNothing);
    expect(find.bySemanticsLabel('Deselect all songs'), findsOneWidget);

    await _tap(tester, find.text('Deselect all'));
    _expectNotSelecting(shell);
    handle.dispose();
  });

  testWidgets('⋮ › Select songs: none ticked says so, and unticking all stays', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    shell.h.container.read(songSelectionProvider.notifier).start((
      'test',
      MainTab.home.name,
    ), shell.songIds);
    await tester.pumpAndSettle();
    expect(find.text('Select songs'), findsOneWidget);
    expect(find.text('0 selected'), findsNothing);
    await _tap(tester, _row(1));
    expect(find.text('1 selected'), findsOneWidget);
    await _tap(tester, _row(1));
    expect(find.text('Select songs'), findsOneWidget);
    await _tap(tester, find.text('Select all'));
    await _tap(tester, find.text('Deselect all'));
    expect(find.text('Select songs'), findsOneWidget);
    expect(shell.selection.isActive, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    _expectNotSelecting(shell);
  });

  testWidgets('the count is a live header, inside the named top bar', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    final handle = tester.ensureSemantics();
    await _longPress(tester, 0);
    expect(
      tester.getSemantics(find.text('1 selected')),
      isSemantics(label: '1 selected', isHeader: true, isLiveRegion: true),
    );
    expect(find.bySemanticsLabel('Selected songs'), findsOneWidget);
    expect(find.bySemanticsLabel('Actions for the selected songs'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('✕ leaves', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    await _longPress(tester, 0);
    await _tap(tester, find.byTooltip('Close selection'));
    _expectNotSelecting(shell);
  });

  for (final onRow in [false, true]) {
    testWidgets('a double tap on ${onRow ? 'the last ticked song' : '✕'} does nothing more', (
      tester,
    ) async {
      final shell = _Shell();
      await shell.pump(tester);
      final pressed = <String>[];
      _tabNavigator(tester).push(
        MaterialPageRoute<void>(
          builder: (_) => _SongsPage(
            listKey: 'pushed',
            songIds: shell.songIds,
            title: _pushedPageText,
            onTopTap: () => pressed.add('top bar'),
            onPlay: () => pressed.add('song'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _longPress(tester, 1);
      await doubleTap(tester, onRow ? _row(1) : find.byTooltip('Close selection'));
      await tester.pumpAndSettle();
      _expectNotSelecting(shell);
      expect(pressed, isEmpty);
    });
  }

  testWidgets('system Back leaves selection mode without popping the page; then pops it', (
    tester,
  ) async {
    final shell = _Shell();
    await shell.pump(tester);
    await shell.pushPageOnTab(tester);
    await _longPress(tester, 2);
    _expectSelecting(tester, 1);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    _expectNotSelecting(shell);
    expect(find.text(_pushedPageText), findsOneWidget, reason: 'the page stays');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(_pushedPageText), findsNothing, reason: 'Back works as before');
  });

  testWidgets('Back on the More menu closes only the menu; the next Back leaves (R2-G02)', (
    tester,
  ) async {
    final shell = _Shell();
    await shell.pump(tester);
    await _longPress(tester, 1);
    await _tap(tester, find.descendant(of: _actionBar, matching: find.text('More')));
    expect(find.text('Play next'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Play next'), findsNothing, reason: 'the menu closed');
    _expectSelecting(tester, 1);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    _expectNotSelecting(shell);
  });

  for (final rows in [
    [1],
    [1, 2],
  ]) {
    testWidgets('Back on the Add to playlist sheet (${rows.length} songs) keeps the selection '
        '(R2-G02)', (tester) async {
      final shell = _Shell();
      await shell.pump(tester);
      await _longPress(tester, rows.first);
      for (final row in rows.skip(1)) {
        await _tap(tester, _row(row));
      }
      await tester.tap(find.descendant(of: _actionBar, matching: find.text('Add to playlist')));
      await shell.settleAsync(tester);
      expect(find.text('Favourites'), findsWidgets, reason: 'the sheet is open');

      await tester.binding.handlePopRoute();
      await shell.settleAsync(tester);
      expect(find.text('Favourites'), findsNothing, reason: 'the sheet closed');
      _expectSelecting(tester, rows.length);
    });
  }

  for (final rows in [
    [1],
    [1, 2],
  ]) {
    for (final (way, close) in [
      ('Cancel', (WidgetTester tester) => tester.tap(find.text('Cancel'))),
      ('Back', (WidgetTester tester) => tester.binding.handlePopRoute()),
    ]) {
      testWidgets('$way on New playlist after Add to playlist (${rows.length} songs) keeps the '
          'selection (R3-B01)', (tester) async {
        final shell = _Shell();
        await shell.pump(tester);
        await _longPress(tester, rows.first);
        for (final row in rows.skip(1)) {
          await _tap(tester, _row(row));
        }
        await tester.tap(find.descendant(of: _actionBar, matching: find.text('Add to playlist')));
        await shell.settleAsync(tester);
        await tester.tap(find.text('New playlist').first);
        await shell.settleAsync(tester);
        expect(find.text('Create'), findsOneWidget, reason: 'the New playlist sheet is open');

        await close(tester);
        await shell.settleAsync(tester);
        expect(find.text('Create'), findsNothing, reason: 'the sheet closed');
        _expectSelecting(tester, rows.length);
      });
    }
  }

  testWidgets('Create on New playlist after Add to playlist leaves selection mode', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    await _longPress(tester, 1);
    await _tap(tester, _row(2));
    await tester.tap(find.descendant(of: _actionBar, matching: find.text('Add to playlist')));
    await shell.settleAsync(tester);
    await tester.tap(find.text('New playlist').first);
    await shell.settleAsync(tester);

    await tester.tap(find.text('Create'));
    await shell.settleAsync(tester);
    _expectNotSelecting(shell);
    expect(find.text('Added 2 songs to “New playlist”'), findsOneWidget);
  });

  testWidgets('Add to playlist: adding leaves selection mode, only taking a song out does not', (
    tester,
  ) async {
    final shell = _Shell();
    await shell.pump(tester);
    for (final (button, message) in [
      ('Add to 1 playlist', 'Added to Favourites'),
      ('Remove from 1 playlist', 'Removed from Favourites'),
    ]) {
      await _longPress(tester, 1);
      await tester.tap(find.descendant(of: _actionBar, matching: find.text('Add to playlist')));
      await shell.settleAsync(tester);
      await tester.tap(find.text('Favourites'));
      await tester.pump();
      await tester.tap(find.text(button));
      await shell.settleAsync(tester);
      expect(find.text(message), findsOneWidget);
      if (message.startsWith('Added')) _expectNotSelecting(shell);
    }
    _expectSelecting(tester, 1);
  });

  testWidgets('Add to playlist leaves out a ticked song that is no longer on the phone', (
    tester,
  ) async {
    final shell = _Shell();
    await shell.pump(tester);
    await _longPress(tester, 1);
    await _tap(tester, _row(2));
    await tester.runAsync(() => markMissing(shell.h.db, [shell.songIds[1]]));
    await tester.tap(find.descendant(of: _actionBar, matching: find.text('Add to playlist')));
    await shell.settleAsync(tester);
    await tester.tap(find.text('New playlist').first);
    await shell.settleAsync(tester);
    await tester.tap(find.text('Create'));
    await shell.settleAsync(tester);
    expect(find.text('Added to “New playlist”'), findsOneWidget);
  });

  testWidgets('a slow write of Add to playlist does not end a newer selection', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    await _longPress(tester, 1);
    await tester.tap(find.descendant(of: _actionBar, matching: find.text('Add to playlist')));
    await shell.settleAsync(tester);
    await tester.tap(find.text('Favourites'));
    await tester.pump();
    // Something else writes for a while: a scan, a restore, tags that come in.
    final other = Completer<void>();
    late Future<void> busy;
    await tester.runAsync(() async {
      final begun = Completer<void>();
      busy = shell.h.db.transaction(() async {
        await shell.h.db.customSelect('SELECT 1').get();
        begun.complete();
        await other.future;
      });
      await begun.future;
    });
    await tester.tap(find.text('Add to 1 playlist'));
    await shell.settleAsync(tester);
    expect(find.text('Add to 1 playlist'), findsNothing, reason: 'the sheet is closed');
    // The user goes on: ends this selection and ticks other songs.
    shell.h.container.read(songSelectionProvider.notifier).exit();
    await tester.pumpAndSettle();
    await _longPress(tester, 2);
    await _tap(tester, _row(3));
    expect(shell.selection.selectedIds, hasLength(2));
    await tester.runAsync(() async {
      other.complete();
      await busy;
    });
    await shell.settleAsync(tester);
    expect(find.text('Added to Favourites'), findsOneWidget);
    expect(shell.selection.selectedIds, hasLength(2), reason: 'the new ticks');
  });

  testWidgets(
    'Add to playlist leaves selection mode, also when the list was sorted anew meanwhile',
    (tester) async {
      final shell = _Shell();
      await shell.pump(tester);
      await _longPress(tester, 1);
      await _tap(tester, _row(3));
      await tester.tap(find.descendant(of: _actionBar, matching: find.text('Add to playlist')));
      await shell.settleAsync(tester);
      await tester.tap(find.text('Favourites'));
      await tester.pump();
      // As SelectableSongList does when its list is sorted anew.
      shell.h.container
          .read(songSelectionProvider.notifier)
          .updateList(shell.selection.listKey!, shell.songIds.reversed.toList());
      await tester.pump();
      await tester.tap(find.text('Add to 1 playlist'));
      await shell.settleAsync(tester);
      expect(find.textContaining('Added'), findsOneWidget);
      expect(
        shell.selection.isActive,
        isFalse,
        reason: 'selection ends after the songs were added',
      );
    },
  );

  testWidgets('switching tab leaves', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    await _longPress(tester, 0);
    shell.h.container.read(currentTabProvider.notifier).select(MainTab.library);
    await tester.pumpAndSettle();
    _expectNotSelecting(shell);
  });

  testWidgets('leaving the page leaves: a page pushed or popped on the tab', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    await _longPress(tester, 0);
    await shell.pushPageOnTab(tester);
    _expectNotSelecting(shell);

    await _longPress(tester, 0);
    _expectSelecting(tester, 1);
    _tabNavigator(tester).pop();
    await tester.pumpAndSettle();
    _expectNotSelecting(shell);
  });

  testWidgets('a page over the whole shell (Now playing) leaves; a sheet does not', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    await _longPress(tester, 0);

    showModalBottomSheet<void>(
      context: shell.rootKey.currentContext!,
      builder: (_) => const SizedBox(height: 200, child: Text('A sheet')),
    );
    await tester.pumpAndSettle();
    expect(shell.selection.isActive, isTrue, reason: 'a sheet leaves the page in place');
    shell.rootKey.currentState!.pop();
    await tester.pumpAndSettle();

    // Now playing is a full-screen page on the root navigator (app_gate.dart).
    shell.rootKey.currentState!.push(
      MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const Scaffold()),
    );
    await tester.pumpAndSettle();
    expect(shell.selection.isActive, isFalse);
  });

  testWidgets('on a playlist page: Remove takes the songs out, with Undo; Delete from phone is '
      'in More (R1-D05)', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    final repo = shell.h.container.read(playlistRepositoryProvider);
    final id = (await tester.runAsync(() async {
      final id = await repo.create('Road trip');
      await repo.addSongs(id, shell.songIds);
      return id;
    }))!;
    shell.listKeyForAllTabs = playlistListKey(id);
    // Rebuild the tab page with the playlist's list key.
    _tabNavigator(tester).pushReplacement(
      shell._tabRoute(
        const RouteSettings(),
        tab: MainTab.home,
        rootScrollController: ScrollController(),
      ),
    );
    await tester.pumpAndSettle();

    await _longPress(tester, 0);
    await _tap(tester, _row(2));
    expect(find.descendant(of: _actionBar, matching: find.text('Delete')), findsNothing);
    await _tap(tester, find.descendant(of: _actionBar, matching: find.text('More')));
    expect(find.text('Delete from phone'), findsOneWidget);
    // The menu keeps 12 dp from the screen's edge (design "Menus: Morph").
    final screenWidth = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    final menuRight = tester.getRect(find.byType(AppMenuChoice).first).right;
    expect(menuRight, lessThanOrEqualTo(screenWidth - 12 + 0.01));
    expect(menuRight, greaterThan(screenWidth - 40));
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    // The nav bar comes back in the action bar's place.
    await doubleTap(tester, find.descendant(of: _actionBar, matching: find.text('Remove')));
    await pumpMessage(tester);
    expect(tester.widget<AppBottomNav>(_nav).selectedIndex, 0);
    await shell.settleAsync(tester);
    _expectNotSelecting(shell);
    Future<List<int>> entries() async => [for (final e in await repo.entries(id)) e.songId];
    expect(await tester.runAsync(entries), [shell.songIds[1], shell.songIds[3]]);
    // Says how many (review R2-F07).
    expect(find.text('Removed 2 songs from “Road trip”'), findsOneWidget);
    expect(shell.deletes, isEmpty, reason: 'no file is deleted');

    await _tap(tester, find.text('Undo'));
    await shell.settleAsync(tester);
    expect(await tester.runAsync(entries), shell.songIds);
  });

  testWidgets('Delete sends the ticked songs in list order', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    await _longPress(tester, 3);
    await _tap(tester, _row(0));
    await _tap(tester, _row(2));

    await _tap(tester, find.descendant(of: _actionBar, matching: find.text('Delete')));
    expect(shell.deletes, hasLength(1));
    expect(shell.deletes.single.songIds, [shell.songIds[0], shell.songIds[2], shell.songIds[3]]);
    expect(shell.deletes.single.place, isNull, reason: 'several songs get the floating Undo');
  });

  testWidgets('Delete of one song says which list it came from', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    await _longPress(tester, 1);
    await _tap(tester, find.descendant(of: _actionBar, matching: find.text('Delete')));
    final call = shell.deletes.single;
    expect(call.songIds, [shell.songIds[1]]);
    expect(call.place?.listKey, ('test', MainTab.home.name));
    expect(call.place?.songIds, shell.songIds);
  });

  testWidgets('More › Play next queues the ticked songs in list order and leaves', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    // Something plays, as when anyone queues a song.
    await tester.runAsync(
      () => shell.h.controller.playSongs([shell.songIds[1]], listName: 'Made-up list'),
    );
    await shell.settleAsync(tester);
    await _longPress(tester, 2);
    await _tap(tester, _row(0));

    await _tap(tester, find.descendant(of: _actionBar, matching: find.text('More')));
    final playNext = find.text('Play next');
    expect(
      tester.getBottomLeft(playNext).dy,
      lessThan(tester.getTopLeft(_actionBar).dy),
      reason: 'the menu opens above the bar',
    );
    await tester.tap(playNext);
    await shell.settleAsync(tester);
    expect(shell.h.queue, [shell.songIds[1], shell.songIds[0], shell.songIds[2]]);
    _expectNotSelecting(shell);
    expect(
      find.text('2 songs play next'),
      findsOneWidget,
      reason: 'the usual snackbar, with the count',
    );
    expect(
      tester.getBottomLeft(find.byType(SnackBar)).dy,
      lessThanOrEqualTo(tester.getTopLeft(_nav).dy),
      reason: 'the snackbar sits above the bars',
    );
  });

  /// Ticks [rows] (the first by long-press) and picks [menuItem] under More.
  Future<void> queuePicked(
    WidgetTester tester,
    _Shell shell,
    List<int> rows,
    String menuItem,
  ) async {
    await _longPress(tester, rows.first);
    for (final row in rows.skip(1)) {
      await _tap(tester, _row(row));
    }
    await _tap(tester, find.descendant(of: _actionBar, matching: find.text('More')));
    await tester.tap(find.text(menuItem));
    await shell.settleAsync(tester);
  }

  for (final (menuItem, message) in [
    ('Play next', '2 songs play next'),
    ('Add to end of queue', 'Added to the end of the queue'),
  ]) {
    testWidgets('$menuItem with the playing song among the picks queues the others; '
        'Undo takes them all out', (tester) async {
      final shell = _Shell();
      await shell.pump(tester);
      final ids = shell.songIds;
      await tester.runAsync(() => shell.h.controller.playSongs([ids[1]], listName: 'Made-up list'));
      await shell.settleAsync(tester);

      await queuePicked(tester, shell, [0, 1, 2], menuItem);

      expect(shell.h.queue, [ids[1], ids[0], ids[2]]);
      expect(shell.h.player.state.currentSongId, ids[1]);
      expect(find.text(message), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await shell.settleAsync(tester);
      expect(shell.h.queue, [ids[1]], reason: 'all or nothing');
    });
  }

  testWidgets('Play next of two songs, one of them playing, names the other one', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    final ids = shell.songIds;
    await tester.runAsync(() => shell.h.controller.playSongs([ids[1]], listName: 'Made-up list'));
    await shell.settleAsync(tester);

    await queuePicked(tester, shell, [1, 2], 'Play next');

    expect(shell.h.queue, [ids[1], ids[2]]);
    expect(find.text('“${harnessTitles[2]}” plays next'), findsOneWidget);
  });

  testWidgets('Play next of one song names it, as Queue ⋮ does (R3-B02)', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    final ids = shell.songIds;
    await tester.runAsync(() => shell.h.controller.playSongs([ids[1]], listName: 'Made-up list'));
    await shell.settleAsync(tester);

    await queuePicked(tester, shell, [2], 'Play next');

    expect(shell.h.queue, [ids[1], ids[2]]);
    expect(find.text('“${harnessTitles[2]}” plays next'), findsOneWidget);
    expect(find.text('Plays next'), findsNothing);
  });

  testWidgets('Play next of several songs with no queue plays them in list order', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    final ids = shell.songIds;

    await queuePicked(tester, shell, [0, 1, 2], 'Play next');

    expect(shell.h.queue, [ids[0], ids[1], ids[2]]);
    expect(shell.h.player.state.currentSongId, ids[0]);
  });

  testWidgets('the bars are see-through: a veil at the top, glass at the bottom', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    await _longPress(tester, 0);
    final veil = find.descendant(of: _topBar, matching: find.byType(GlassVeilPane));
    expect(tester.widget<GlassVeilPane>(veil).kind, GlassKind.pageVeil);
    final glass = find.descendant(of: _actionBar, matching: find.byType(GlassPane));
    expect(tester.widget<GlassPane>(glass).kind, GlassKind.bottomBar);

    // Beside the buttons the bar takes the tap: the row under it stays as it is.
    await tester.tapAt(tester.getTopLeft(_topBar) + const Offset(200, 5));
    await tester.pumpAndSettle();
    _expectSelecting(tester, 1);
  });

  testWidgets('a snackbar while selecting sits above the action bar', (tester) async {
    final shell = _Shell();
    await shell.pump(tester);
    await _longPress(tester, 0);
    ScaffoldMessenger.of(shell.rootKey.currentContext!).showSnackBar(
      const SnackBar(content: Text('Something happened'), behavior: SnackBarBehavior.floating),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.byType(SnackBar)).dy,
      lessThanOrEqualTo(tester.getTopLeft(_actionBar).dy),
    );
  });

  for (final variant in themeVariants) {
    testWidgets('both bars fit with system insets (${variant.name})', (tester) async {
      const statusBar = 24.0;
      const gestureBar = 16.0;
      final shell = _Shell();
      await shell.pump(tester, brightness: variant.brightness, textScale: variant.textScale);
      tester.view.padding = FakeViewPadding(
        top: statusBar * tester.view.devicePixelRatio,
        bottom: gestureBar * tester.view.devicePixelRatio,
      );
      await _longPress(tester, 0);
      _expectSelecting(tester, 1);

      final topBar = tester.getRect(_topBar);
      final actionBar = tester.getRect(_actionBar);
      final screen = tester.getRect(find.byType(AppShell));
      expect(topBar.top, screen.top);
      expect(actionBar.bottom, screen.bottom);
      if (variant.textScale == 1) {
        expect(topBar.height, statusBar + 64 + AppTopBar.veilOverhang);
        expect(actionBar.height, gestureBar + 72);
      }
      final context = tester.element(_topBar);
      expect(
        Theme.of(context).colorScheme.brightness,
        variant.brightness,
        reason: 'checked in the theme the name says',
      );
      expect(MediaQuery.textScalerOf(context).scale(10), 10 * variant.textScale);
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull, reason: 'no overflow');
    });
  }
}
