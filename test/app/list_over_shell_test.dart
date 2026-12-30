import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/selection/selection_action_bar.dart';
import 'package:music_player/app/selection/selection_top_bar.dart';
import 'package:music_player/app/routes.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/shell/list_over_shell.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/app/wiring/now_playing_front.dart';
import 'package:music_player/app/wiring/player_wiring.dart' as wiring;
import 'package:music_player/app/app.dart';
import 'package:music_player/core/cover_flight/cover_place.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/navigation/list_place.dart';
import 'package:music_player/core/selection/song_selection.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/core/widgets/double_tap_guard.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/home/home_page.dart';
import 'package:music_player/features/library/progression_songs_page.dart';
import 'package:music_player/features/library/song_list_page.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/opening/now_playing_route.dart';
import 'package:music_player/features/player_bar/player_bar.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/progressions/chord_progressions_page.dart';
import 'package:music_player/shared/progressions/open_progressions.dart';

import '../core/ui_test_kit.dart';
import '../data/chords/library_progressions_kit.dart';
import '../data/chords/progression_test_kit.dart';
import '../features/player_bar/player_test_kit.dart';
import '../shared/progressions/progressions_page_kit.dart' show savePicture;

/// The songs of a chord progression lie over the whole shell, opened from the page "Chord
/// progressions", which can lie over a sheet or over Now playing. They still have the mini player and
/// selection mode, as a list in a tab.

class _FastSetting extends ChordsSettingsController {
  @override
  ChordsSettings build() => const ChordsSettings();
}

const _playerText = 'Now playing stand-in';
const _playingListText = 'the list it plays from';
const _axisPlace = ListPlace(ListSource.progression, 'axis');

final _page = find.byType(ProgressionSongsPage);
final _frame = find.byType(ListOverShell);
final _topBar = find.byType(SelectionTopBar);
final _actionBar = find.byType(SelectionActionBar);
final _miniPlayer = find.byType(MiniPlayer).hitTestable();

late PlayerHarness h;
late FakeSongTrashService trash;

NavigatorState _root() => h.container.read(rootNavigatorKeyProvider).currentState!;
SongSelectionState _selection() => h.container.read(songSelectionProvider);
Finder _song(int index) => find.text(harnessTitles[index]).hitTestable();
Finder _action(String label) => find.descendant(of: _actionBar, matching: find.text(label));

/// Lets the database finish in real time while the pages move.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await _settle(tester);
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await _settle(tester);
}

Future<void> _select(WidgetTester tester, List<int> songs) async {
  await tester.longPress(_song(songs.first));
  await _settle(tester);
  for (final song in songs.skip(1)) {
    await _tap(tester, _song(song));
  }
}

/// The tab's own page, with a sheet that has something typed in it.
class _TabRoot extends StatelessWidget {
  const _TabRoot(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          useRootNavigator: true,
          isScrollControlled: true,
          builder: (context) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TextField(),
              TextButton(
                onPressed: () => openChordProgressions(context),
                child: const Text('All chord progressions'),
              ),
            ],
          ),
        ),
        child: Text('a sheet on $name'),
      ),
    ),
  );
}

Finder _homeScroll() => find
    .descendant(
      of: find.byType(HomePage),
      matching: find.byWidgetPredicate(
        (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    )
    .first;

/// The app's shell, player, pages and wiring over a made-up library: all but the last two of its
/// eight songs have the axis progression.
Future<void> _start(
  WidgetTester tester, {
  Size size = phoneSize,
  Brightness brightness = Brightness.light,
  double textScale = 1,
  FakeViewPadding insets = FakeViewPadding.zero,
  bool hasRealTabs = false,
}) async {
  usePhoneWindow(tester, size: size);
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  trash = FakeSongTrashService();
  h = (await tester.runAsync(() async {
    final harness = await PlayerHarness.start(
      overrides: [
        ...wiring.playerOverrides(),
        ...featureActionOverrides(),
        knownProgressionsProvider.overrideWithValue(realKnownProgressions),
        chordsSettingsProvider.overrideWith(_FastSetting.new),
        songTrashServiceProvider.overrideWithValue(trash),
      ],
    );
    for (final id in harness.songIds.take(6)) {
      await seedChords(harness.db, id, times(12, 'C G Am F'));
    }
    return harness;
  }))!;
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(h.dispose);
    await tester.pump(const Duration(seconds: 1));
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: h.container,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: h.container.read(rootNavigatorKeyProvider),
        navigatorObservers: [
          h.container.read(nowPlayingObserverProvider),
          h.container.read(rootDoubleTapObserverProvider),
        ],
        theme: buildAppTheme(AppThemeChoice.system, brightness),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, app) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: DoubleTapGuard(child: GlassHost(isTransparencyReduced: false, child: app!)),
        ),
        home: Consumer(
          builder: (context, ref, _) => AppShell(
            miniPlayer: ref.watch(miniPlayerViewModelProvider.select((state) => state != null))
                ? PlayerBar(onOpen: () => _root().push(_player()))
                : null,
            tabRouteBuilder: hasRealTabs
                ? buildTabRoute
                : (settings, {required tab, required rootScrollController}) =>
                      MaterialPageRoute<void>(
                        settings: settings,
                        builder: (_) => _TabRoot(tab.name),
                      ),
          ),
        ),
      ),
    ),
  );
  await _settle(tester);
}

/// Now playing's own route and its "Playing from", around a plain page.
Route<void> _player() => NowPlayingRoute(
  builder: (_) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(_playerText),
          Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => ref.read(nowPlayingHostProvider).openPlayingList(context),
              child: const Text(_playingListText),
            ),
          ),
          Builder(
            builder: (context) => TextButton(
              onPressed: () => openChordProgressions(context),
              child: const Text('All chord progressions'),
            ),
          ),
        ],
      ),
    ),
  ),
);

/// The list of the page on top, not the row of genre buttons in it.
Finder _downScroll() => find
    .byWidgetPredicate(
      (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
    )
    .hitTestable();

/// To the middle of the page: at its top or end the bars lie over a row, and a tap would miss it.
Future<void> _scrollTo(WidgetTester tester, Finder row) async {
  await tester.scrollUntilVisible(row, 200, scrollable: _downScroll());
  await Scrollable.ensureVisible(tester.element(row), alignment: 0.5);
  await _settle(tester);
}

Future<void> _openSongs(WidgetTester tester) async {
  await tester.runAsync(
    () => h.container.listen(libraryProgressionsProvider.future, (_, _) {}).read(),
  );
  await _settle(tester);
  final card = find.text('Axis progression');
  await _scrollTo(tester, card);
  await _tap(tester, card);
  expect(_page.hitTestable(), findsOneWidget);
}

/// By the way of the user: "Chord progressions", then a tap on the card.
Future<void> _startOnSongs(
  WidgetTester tester, {
  Size size = phoneSize,
  Brightness brightness = Brightness.light,
  double textScale = 1,
  FakeViewPadding insets = FakeViewPadding.zero,
  bool isPlaying = false,
}) async {
  await _start(tester, size: size, brightness: brightness, textScale: textScale, insets: insets);
  if (isPlaying) await _playAll(tester);
  openChordProgressions(_root().context);
  await _openSongs(tester);
}

Future<void> _playAll(WidgetTester tester) async {
  await tester.runAsync(() => h.controller.playSongs(h.songIds, listName: 'Library'));
  await _settle(tester);
}

/// Opens Now playing as a tap on a widget or a notification does.
Future<void> _openPlayer(WidgetTester tester) async {
  _root().push(_player());
  await _settle(tester);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('no Search and no navigation bar; the mini player comes with the first song', (
    tester,
  ) async {
    await _startOnSongs(tester);
    expect(find.byTooltip('Search').hitTestable(), findsNothing);
    expect(find.byTooltip('Back').hitTestable(), findsOneWidget);
    expect(find.byType(AppBottomNav).hitTestable(), findsNothing);
    expect(_miniPlayer, findsNothing);

    await _tap(tester, _song(1));
    expect(_miniPlayer, findsOneWidget);
    expect(find.descendant(of: _miniPlayer, matching: find.text(harnessTitles[1])), findsWidgets);
    expect(h.player.state.isPlaying, isTrue);
    await _tap(tester, find.byTooltip('Pause').hitTestable());
    expect(h.player.state.isPlaying, isFalse);
  });

  testWidgets('Back ends the selection, then closes the page, then "Chord progressions"; the '
      'sheet below is as it was', (tester) async {
    await _start(tester);
    await _tap(tester, find.text('a sheet on home'));
    await tester.enterText(find.byType(TextField), 'half a word');
    await _tap(tester, find.text('All chord progressions'));
    await _openSongs(tester);

    await _select(tester, [1, 2]);
    expect(find.descendant(of: _topBar, matching: find.text('2 selected')), findsOneWidget);
    expect(_actionBar.hitTestable(), findsOneWidget);

    await _back(tester);
    expect(_selection().isActive, isFalse);
    expect(_topBar, findsNothing);
    expect(_actionBar, findsNothing);
    expect(_page.hitTestable(), findsOneWidget, reason: 'the page stays');

    await _back(tester);
    expect(_page, findsNothing);
    expect(find.byType(ChordProgressionsPage).hitTestable(), findsOneWidget);

    await _back(tester);
    expect(find.byType(ChordProgressionsPage), findsNothing);
    expect(find.text('half a word').hitTestable(), findsOneWidget);
  });

  testWidgets('the shell below does not show the bars of a selection made here', (tester) async {
    await _startOnSongs(tester);
    await _select(tester, [1]);
    expect(find.byType(SelectionTopBar, skipOffstage: false), findsOneWidget);
    expect(find.byType(SelectionActionBar, skipOffstage: false), findsOneWidget);
  });

  // A covered page does not hear of a selection by itself; turning the phone builds it again.
  testWidgets('turning the phone keeps the selection, with the bars only on the page on top', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _startOnSongs(tester);

    Future<void> selectAndTurn(String below) async {
      await _select(tester, [1]);
      tester.view.physicalSize = tester.view.physicalSize.flipped;
      await _settle(tester);
      expect(_selection().selectedIds, hasLength(1), reason: 'kept over $below');
      expect(
        find.byType(SelectionActionBar, skipOffstage: false),
        findsOneWidget,
        reason: 'not in $below',
      );
      tester.view.physicalSize = tester.view.physicalSize.flipped;
      await _settle(tester);
      expect(_selection().selectedIds, hasLength(1), reason: 'turned back');
    }

    await selectAndTurn('the shell');
    await _back(tester);
    await _tap(tester, find.byTooltip('More for ${harnessTitles[1]}').hitTestable());
    await _tap(tester, find.text('Go to album'));
    await selectAndTurn('the songs under the album');
  });

  testWidgets('a page that covers the list, or closes it, ends the selection; a sheet does not', (
    tester,
  ) async {
    await _startOnSongs(tester, isPlaying: true);
    await _select(tester, [1]);
    await _tap(tester, _action('Add to playlist'));
    expect(find.text('Favourites'), findsWidgets);
    await _back(tester);
    expect(_selection().selectedIds, {h.songIds[1]});

    await _openPlayer(tester);
    expect(_selection().isActive, isFalse, reason: 'covered');
    await _back(tester);
    expect(_page.hitTestable(), findsOneWidget);

    await _select(tester, [1]);
    _root().pop();
    await _settle(tester);
    expect(_page, findsNothing);
    expect(_selection().isActive, isFalse, reason: 'closed');
  });

  testWidgets('Delete from the selection: the message and its Undo show on the page', (
    tester,
  ) async {
    await _startOnSongs(tester, isPlaying: true);
    await _select(tester, [1, 2]);
    await _tap(tester, _action('Delete'));
    expect(trash.trashed, hasLength(2));
    expect(_selection().isActive, isFalse);
    expect(_song(1), findsNothing);
    expect(_miniPlayer, findsOneWidget);

    final undo = find.text('Undo').hitTestable();
    expect(undo, findsOneWidget);
    expect(tester.getRect(undo).bottom, lessThan(tester.getRect(_miniPlayer).top));
    await _tap(tester, undo);
    expect(trash.trashed, isEmpty);
    expect(_song(1), findsOneWidget);
    expect(_song(2), findsOneWidget);
  });

  testWidgets('one song deleted from the selection leaves Undo in its place', (tester) async {
    await _startOnSongs(tester);
    await _select(tester, [1]);
    await _tap(tester, _action('Delete'));
    expect(_song(1), findsNothing);
    await _tap(tester, find.text('Undo').hitTestable());
    expect(_song(1), findsOneWidget);
    expect(trash.trashed, isEmpty);
  });

  testWidgets('Add to playlist from the selection says so above the mini player', (tester) async {
    await _startOnSongs(tester, isPlaying: true);
    await _select(tester, [1, 2]);
    await _tap(tester, _action('Add to playlist'));
    await _tap(tester, find.text('New playlist').first);
    await _tap(tester, find.text('Create'));
    expect(_selection().isActive, isFalse);
    final message = find.text('Added 2 songs to “New playlist”').hitTestable();
    expect(message, findsOneWidget);
    expect(tester.getRect(message).bottom, lessThan(tester.getRect(_miniPlayer).top));
  });

  testWidgets('"Go to album" opens the album in the same frame; Back returns here', (tester) async {
    await _startOnSongs(tester, isPlaying: true);
    await _tap(tester, find.byTooltip('More for ${harnessTitles[1]}').hitTestable());
    await _tap(tester, find.text('Go to album'));
    final album = find.byType(SongListPage).hitTestable();
    expect(album, findsOneWidget);
    expect(find.ancestor(of: album, matching: _frame), findsOneWidget);
    expect(find.byTooltip('Search').hitTestable(), findsNothing);
    expect(_miniPlayer, findsOneWidget);

    await _select(tester, [1]);
    expect(
      find.byType(SelectionActionBar, skipOffstage: false),
      findsOneWidget,
      reason: 'only on the page on top',
    );
    await _back(tester);
    expect(_selection().isActive, isFalse);
    expect(album, findsOneWidget);
    await _back(tester);
    expect(_page.hitTestable(), findsOneWidget);
  });

  testWidgets('the mini player opens Now playing; Back returns to the songs', (tester) async {
    await _startOnSongs(tester, isPlaying: true);
    await tester.tap(_miniPlayer);
    await _settle(tester);
    expect(h.container.read(nowPlayingObserverProvider).isOpen, isTrue);
    expect(_page.hitTestable(), findsNothing);
    _root().pop();
    await _settle(tester);
    expect(_page.hitTestable(), findsOneWidget);
  });

  testWidgets('over an open Now playing, the mini player shows that one', (tester) async {
    await _start(tester);
    await _playAll(tester);
    await _openPlayer(tester);
    await _tap(tester, find.text('All chord progressions'));
    await _openSongs(tester);
    await tester.tap(_miniPlayer);
    await _settle(tester);
    expect(find.text(_playerText, skipOffstage: false), findsOneWidget, reason: 'never a second');
    expect(find.text(_playerText).hitTestable(), findsOneWidget);
    expect(_page, findsNothing);
    await _back(tester);
    expect(find.text('a sheet on home').hitTestable(), findsOneWidget);
  });

  testWidgets('Now playing asked for from outside comes to the front, also while selecting', (
    tester,
  ) async {
    await _start(tester);
    await _playAll(tester);
    await _openPlayer(tester);
    await _tap(tester, find.text('All chord progressions'));
    await _openSongs(tester);
    await _select(tester, [1]);
    showNowPlaying(_root(), isOpen: true);
    await _settle(tester);
    expect(find.text(_playerText).hitTestable(), findsOneWidget);
    expect(_selection().isActive, isFalse);
  });

  testWidgets('the shell’s cover can still fly after the page was open', (tester) async {
    await _start(tester);
    await _playAll(tester);
    final place = h.container.read(miniCoverPlaceProvider);
    final before = place.spot;
    expect(before, isNotNull);
    openChordProgressions(_root().context);
    await _openSongs(tester);
    expect(place.spot, isNull, reason: 'the shell is covered, and this cover does not fly');
    await _back(tester);
    await _back(tester);
    expect(place.spot, before);
  });

  testWidgets('from Home\'s tile to the songs, and Back the same way', (tester) async {
    await _start(tester, hasRealTabs: true);
    await _playAll(tester);
    final tile = find.text('Chord progressions');
    await tester.scrollUntilVisible(tile, 200, scrollable: _homeScroll());
    await _settle(tester);
    // The mini player and the tabs lie over the end of the page.
    await tester.drag(_homeScroll(), const Offset(0, -300));
    await _settle(tester);
    expect(find.text('1 in your songs').hitTestable(), findsOneWidget);
    await _tap(tester, tile);
    expect(find.textContaining('1 known chord progression detected.'), findsOneWidget);

    final card = find.text('Axis progression');
    await _scrollTo(tester, card);
    await _tap(tester, card);
    expect(_page.hitTestable(), findsOneWidget);
    expect(find.byType(PlayerBar).hitTestable(), findsOneWidget);

    await _back(tester);
    expect(find.byType(ProgressionSongsPage), findsNothing);
    expect(find.byType(ChordProgressionsPage).hitTestable(), findsOneWidget);
    await _back(tester);
    expect(find.byType(ChordProgressionsPage), findsNothing);
    expect(find.text('1 in your songs').hitTestable(), findsOneWidget);
    expect(find.byType(PlayerBar).hitTestable(), findsOneWidget);
    expect(h.container.read(currentTabProvider), MainTab.home);
  });

  group('"Playing from"', () {
    testWidgets('shows the page that is open below the player, and closes what covers it', (
      tester,
    ) async {
      await _startOnSongs(tester);
      await _tap(tester, find.text('Play').hitTestable());
      await _tap(tester, find.byTooltip('More for ${harnessTitles[1]}').hitTestable());
      await _tap(tester, find.text('Go to album'));
      await _openPlayer(tester);
      await _tap(tester, find.text(_playingListText));

      expect(find.text(_playerText, skipOffstage: false), findsNothing);
      expect(find.byType(SongListPage), findsNothing);
      expect(find.byType(ProgressionSongsPage, skipOffstage: false), findsOneWidget);
      expect(_page.hitTestable(), findsOneWidget);
      expect(h.container.read(currentTabProvider), MainTab.home);
      await _back(tester);
      expect(find.byType(ChordProgressionsPage).hitTestable(), findsOneWidget);
    });

    testWidgets('opens it in the Library tab when it is not open below', (tester) async {
      await _startOnSongs(tester);
      await _tap(tester, find.text('Play').hitTestable());
      await _back(tester);
      await _openPlayer(tester);
      await _tap(tester, find.text(_playingListText));
      expect(h.container.read(currentTabProvider), MainTab.library);
      expect(_page.hitTestable(), findsOneWidget);
      expect(_frame, findsNothing, reason: 'the shell has its own bars');
      expect(find.byTooltip('Search').hitTestable(), findsOneWidget);
      expect(ModalRoute.of(tester.element(_page))!.settings.arguments, _axisPlace);
    });
  });

  const gestureBar = FakeViewPadding(top: 60, bottom: 48);
  for (final (name, size, brightness, textScale) in [
    ('light', phoneSize, Brightness.light, 1.0),
    ('dark', phoneSize, Brightness.dark, 1.0),
    ('small', const Size(360, 640), Brightness.light, 1.0),
    ('small-200', const Size(360, 640), Brightness.light, 2.0),
    ('sideways', const Size(800, 360), Brightness.light, 1.0),
    ('sideways-200', const Size(800, 360), Brightness.dark, 2.0),
  ]) {
    testWidgets('looks: $name', (tester) async {
      await _startOnSongs(
        tester,
        size: size,
        brightness: brightness,
        textScale: textScale,
        insets: gestureBar,
        isPlaying: true,
      );
      expect(tester.takeException(), isNull);
      await savePicture(tester, 'frame-$name');

      // The last row can be scrolled clear of the bars.
      final page = find.descendant(of: _page, matching: find.byType(Scrollable)).first;
      await tester.drag(page, const Offset(0, -3000));
      await _settle(tester);
      final last = harnessTitles[(h.songIds.take(6).toList()..sort(_byTitle)).last - h.songIds[0]];
      expect(
        tester.getRect(find.descendant(of: _page, matching: find.text(last))).bottom,
        lessThan(tester.getRect(_miniPlayer).top),
      );

      await tester.longPress(find.descendant(of: _page, matching: find.text(last)));
      await _settle(tester);
      expect(_actionBar.hitTestable(), findsOneWidget);
      expect(_miniPlayer, findsNothing);
      expect(tester.takeException(), isNull);
      await savePicture(tester, 'frame-$name-selection');
    });
  }
}

int _byTitle(int a, int b) =>
    harnessTitles[a - h.songIds[0]].compareTo(harnessTitles[b - h.songIds[0]]);
