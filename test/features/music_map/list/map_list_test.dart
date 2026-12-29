import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/selection/song_selection.dart';
import 'package:music_player/core/widgets/app_top_bar.dart';
import 'package:music_player/core/widgets/page_bar.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/features/music_map/list/map_list_parts.dart';
import 'package:music_player/features/music_map/list/map_list_place.dart';
import 'package:music_player/features/music_map/list/map_list_view.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/now_playing_song.dart';
import 'package:music_player/shared/song_lists/library_song_row.dart';
import 'package:music_player/shared/song_lists/library_songs.dart';

import '../../../core/ui_test_kit.dart';
import '../../../core/widgets/scrollbar_kit.dart';
import '../town/town_test_kit.dart';

/// Give a folder to look at the pictures: `--dart-define=MAP_PICTURES=<folder>`.
const _pictureFolder = String.fromEnvironment('MAP_PICTURES');

final _l10n = AppLocalizationsEn();

const _firstWords = ['Paper', 'Quiet', 'Silver', 'Northern', 'Hollow', 'Amber', 'Distant'];
const _lastWords = ['Lanterns', 'Harbour', 'Orbit', 'Garden', 'Signal', 'Rain'];
const _artists = ['Night Bus', 'The Tin Kites', 'Mara Fell', 'Low Tide Club'];

String _titleOf(int id) =>
    '${_firstWords[id % _firstWords.length]} ${_lastWords[id % _lastWords.length]} $id';

/// Two lines on a phone, also at the smallest text.
String _longTitleOf(int id) => '${_titleOf(id)} and the ${_titleOf(id + 1)} of the Evening Tide';

LibrarySong _song(int id, String Function(int id) titleOf) => LibrarySong(
  id: id,
  mediaStoreId: id,
  title: titleOf(id),
  artist: _artists[id % _artists.length],
  album: 'Made-up album',
  relativePath: 'Music/',
  durationMs: 180000 + id * 1000 % 90000,
  dateAddedSec: id,
);

MusicMap _map(
  Map<MapKind, List<int>> kinds, {
  List<int> notYet = const [],
  List<int> failed = const [],
  int mixes = 0,
}) => MusicMap(
  songIdsByKind: kinds,
  notYetSongIds: notYet,
  failedSongIds: failed,
  mixSongIds: [for (var i = 0; i < mixes; i++) 900000 + i],
);

List<int> _ids(int first, int count) => [for (var i = 0; i < count; i++) first + i];

/// Jazz 6 songs (100…), ballads 30 (200…), piano 2 (300…), 7 songs not analysed (400…), 3 mixes.
final _small = _map(
  {
    MapKind('Classical'): _ids(300, 2),
    MapKind('Latin'): _ids(200, 30),
    MapKind('Jazz'): _ids(100, 6),
  },
  notYet: _ids(400, 7),
  mixes: 3,
);

final _big = MusicMap(
  songIdsByKind: mapWith(madeUpCounts).songIdsByKind,
  notYetSongIds: _ids(10000, 423),
  failedSongIds: _ids(15000, 3),
  mixSongIds: _ids(20000, 15),
);

/// A town of 20,000 made-up songs in 14 neighbourhoods, from big to small, and 3 songs that failed.
final _city = _map({
  for (var i = 0; i < 14; i++) MapKind('Rock---Style $i'): _ids(100000 * i + 1, 2470 - i * 160),
}, failed: _ids(5000000, 3));

/// Frames the list may stay hidden while it opens at a place.
const _mostHiddenFrames = 6;

const _statusBar = 24.0;
const _shellBars = 140.0;

void main() {
  setUpAll(loadAppFonts);

  late ValueNotifier<MusicMap> map;
  late List<(MapKind, List<int>)> playedKinds;
  late List<(MapListPlace, List<int>, int)> playedSongs;
  late List<int> menus;
  late int walkTaps;

  Future<void> pumpList(
    WidgetTester tester,
    MusicMap shown, {
    MapListPlace? openAt,
    Size size = const Size(411, 800),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    int? nowPlaying,
    String Function(int id) titleOf = _titleOf,
  }) async {
    const pixelRatio = 3.0;
    usePhoneWindow(tester, size: size, pixelRatio: pixelRatio);
    tester.view.padding = const FakeViewPadding(
      top: _statusBar * pixelRatio,
      bottom: _shellBars * pixelRatio,
    );
    map = ValueNotifier(shown);
    addTearDown(map.dispose);
    playedKinds = [];
    playedSongs = [];
    menus = [];
    walkTaps = 0;
    final songs = [
      for (final ids in [...shown.songIdsByKind.values, shown.notYetSongIds, shown.failedSongIds])
        for (final id in ids) _song(id, titleOf),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          librarySongsProvider.overrideWith((ref) => Stream.value(songs)),
          nowPlayingSongProvider.overrideWith(
            (ref) => Stream.value((songId: nowPlaying, isPlaying: false)),
          ),
          artworkProvider.overrideWith((ref, request) async => null),
        ],
        child: RepaintBoundary(
          child: themedApp(
            PageScaffold(
              title: _l10n.mapTitle,
              body: ValueListenableBuilder(
                valueListenable: map,
                builder: (context, map, _) => MapListView(
                  map: map,
                  openAt: openAt,
                  onWalk: map.hasPlacesToWalk ? () => walkTaps++ : null,
                  onPlayKind: (kind, songIds) => playedKinds.add((kind, songIds)),
                  onPlaySong: (place, songIds, index) => playedSongs.add((place, songIds, index)),
                  onSongMenu: (rowContext, song) => menus.add(song.id),
                ),
              ),
            ),
            textScale: textScale,
            brightness: brightness,
          ),
        ),
      ),
    );
    await tester.pump();
    var hiddenFrames = 0;
    while (tester.widget<Opacity>(find.byType(Opacity).first).opacity == 0) {
      expect(++hiddenFrames, lessThanOrEqualTo(_mostHiddenFrames));
      await tester.pump();
    }
    if (openAt != null) return;
    await tester.pump();
    await tester.pump();
  }

  ScrollPosition position(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable).first).position;

  /// Scrolls down until [finder] stands between the bars.
  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    const step = 300.0;
    final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    bool isClear() =>
        finder.evaluate().isNotEmpty && tester.getBottomLeft(finder).dy < height - _shellBars;
    while (!isClear()) {
      final list = position(tester);
      if (list.pixels >= list.maxScrollExtent) fail('$finder is not in the list');
      list.jumpTo(math.min(list.pixels + step, list.maxScrollExtent));
      await tester.pump();
    }
  }

  SongSelectionState selection(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(MapListView)),
  ).read(songSelectionProvider);

  /// What the list says from top to bottom: headings, song ids and buttons.
  Future<List<Object>> readAll(WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 12000) * 3;
    await tester.pump();
    final found = <(double, Object)>[
      for (final e in find.byType(MapListHeading).evaluate())
        (tester.getTopLeft(find.byWidget(e.widget)).dy, (e.widget as MapListHeading).place),
      for (final e in find.byType(SongRow).evaluate())
        (tester.getTopLeft(find.byWidget(e.widget)).dy, (e.widget as SongRow).songId!),
      for (final e in find.byType(MapListMoreButton).evaluate())
        (tester.getTopLeft(find.byWidget(e.widget)).dy, 'button'),
      for (final e in find.byType(MapListMixesLine).evaluate())
        (tester.getTopLeft(find.byWidget(e.widget)).dy, 'mixes'),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, what) in found) what];
  }

  testWidgets('sections, biggest first, four songs each; then not yet; then the mixes', (
    tester,
  ) async {
    await pumpList(tester, _small);
    expect(await readAll(tester), [
      const MapListKind(MapKind('Latin')), 200, 201, 202, 203, 'button', //
      const MapListKind(MapKind('Jazz')), 100, 101, 102, 103, 'button',
      const MapListKind(MapKind('Classical')), 300, 301,
      const MapListNotYet(), 400, 401, 402, 403, 'button',
      'mixes',
    ]);
    expect(find.text('30 songs · All your songs of this kind'), findsOneWidget);
    expect(find.text('2 songs · All your songs of this kind'), findsOneWidget);
    expect(find.text('Show all 30 songs'), findsOneWidget);
    expect(find.text('Show all 7 songs'), findsOneWidget);
    expect(find.textContaining('(3)'), findsOneWidget);
  });

  testWidgets('the row for a walk is a button above the first neighbourhood', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpList(tester, _small);
    final row = find.byType(MapListWalkRow);
    expect(
      tester.getRect(row).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(MapListHeading).first).top),
    );
    final label = '${_l10n.mapWalkButton}\n${_l10n.mapListWalkLine}';
    expect(
      tester.getSemantics(find.text(_l10n.mapWalkButton)),
      isSemantics(isButton: true, hasTapAction: true, label: label),
    );
    tester.semantics.tap(find.semantics.byLabel(label));
    expect(walkTaps, 1);
    handle.dispose();
  });

  testWidgets('everything analysed, no mixes: only neighbourhoods', (tester) async {
    await pumpList(tester, _map({MapKind('Rock'): _ids(1, 4)}));
    expect(await readAll(tester), [const MapListKind(MapKind('Rock')), 1, 2, 3, 4]);
  });

  testWidgets('no song on the map: the text above says so, until the first one is', (tester) async {
    await pumpList(tester, _map(const {}, notYet: _ids(400, 2), failed: _ids(500, 1), mixes: 3));
    expect(find.text(_l10n.mapListIntroNoKinds).hitTestable(), findsOneWidget);
    expect(find.text(_l10n.mapListIntro), findsNothing);
    expect(await readAll(tester), [
      const MapListNotYet(), 400, 401, //
      const MapListFailed(), 500,
      'mixes',
    ]);

    map.value = _map({const MapKind('Jazz'): _ids(400, 1)}, notYet: _ids(401, 1));
    await tester.pump();
    expect(find.text(_l10n.mapListIntro), findsOneWidget);
    expect(find.text(_l10n.mapListIntroNoKinds), findsNothing);
  });

  testWidgets('the dots of two styles of a genre have two shades', (tester) async {
    const styles = [MapKind('Pop---J-pop'), MapKind('Pop---K-pop')];
    await pumpList(tester, _map({styles.first: _ids(1, 4), styles.last: _ids(5, 9)}));
    final headings = tester.widgetList<MapListHeading>(find.byType(MapListHeading));
    expect(
      {for (final h in headings) h.place: h.shade},
      {MapListKind(styles.first): 1, MapListKind(styles.last): 2},
    );
  });

  testWidgets('"Show all" opens in place, "Show fewer" goes back to the heading', (tester) async {
    await pumpList(tester, _small);
    final heading = find.byWidgetPredicate(
      (w) => w is MapListHeading && w.place == const MapListKind(MapKind('Latin')),
    );
    final headingTop = tester.getTopLeft(heading).dy;
    await tester.tap(find.text('Show all 30 songs'));
    await tester.pump();
    expect(tester.getTopLeft(heading).dy, headingTop);
    expect(find.text(_titleOf(204)), findsOneWidget);
    await scrollTo(tester, find.text('Show fewer'));
    expect(heading, findsNothing);
    await tester.tap(find.text('Show fewer'));
    await tester.pump();
    final bar = tester.getBottomLeft(find.byType(PageBar)).dy + AppTopBar.veilOverhang;
    expect(tester.getTopLeft(heading).dy, moreOrLessEquals(bar, epsilon: 1));
    expect(find.text(_titleOf(204)), findsNothing);
    expect(find.text('Show all 30 songs'), findsOneWidget);
  });

  testWidgets('"Show fewer" in the last section never leaves the list scrolled too far', (
    tester,
  ) async {
    await pumpList(tester, _small);
    await scrollTo(tester, find.text('Show all 7 songs'));
    await tester.tap(find.text('Show all 7 songs'));
    await tester.pump();
    await scrollTo(tester, find.text('Show fewer'));
    await tester.tap(find.text('Show fewer'));
    await tester.pumpAndSettle();
    expect(position(tester).pixels, lessThanOrEqualTo(position(tester).maxScrollExtent));
    expect(find.text(_titleOf(400)), findsOneWidget);
  });

  group('opens at', () {
    for (final (name, place, last) in [
      ('the first neighbourhood', const MapListKind(MapKind('Latin')), 140),
      ('one in the middle', const MapListKind(MapKind('Electronic')), 64),
      ('the smallest', const MapListKind(MapKind('Blues')), 24),
      ('"Not on the map yet"', const MapListNotYet(), 423),
    ]) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets('$name, all its songs shown, text $textScale', (tester) async {
          await pumpList(tester, _big, openAt: place, textScale: textScale);
          final heading = find.byWidgetPredicate((w) => w is MapListHeading && w.place == place);
          final bar = tester.getBottomLeft(find.byType(PageBar)).dy + AppTopBar.veilOverhang;
          final top = tester.getTopLeft(heading).dy;
          expect(top, moreOrLessEquals(bar, epsilon: 1));
          expect(tester.widget<Opacity>(find.byType(Opacity).first).opacity, 1);
          final ids = place is MapListKind ? _big.songIdsOf(place.kind) : _big.notYetSongIds;
          expect(ids, hasLength(last));
          await scrollTo(tester, find.text('Show fewer'));
          expect(find.text(_titleOf(ids.last)), findsOneWidget);
        });
      }
    }

    Finder headingOf(MapListPlace place) =>
        find.byWidgetPredicate((w) => w is MapListHeading && w.place == place);

    double barEnd(WidgetTester tester) =>
        tester.getBottomLeft(find.byType(PageBar)).dy + AppTopBar.veilOverhang;

    testWidgets('the last of 14 neighbourhoods with 20,000 songs: few rows are built', (
      tester,
    ) async {
      var built = 0;
      debugOnRebuildDirtyWidget = (element, _) {
        if (element.widget is LibrarySongRow) built++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      final place = MapListKind(_city.songIdsByKind.keys.last);
      await pumpList(tester, _city, openAt: place);
      debugOnRebuildDirtyWidget = null;
      expect(tester.getTopLeft(headingOf(place)).dy, moreOrLessEquals(barEnd(tester), epsilon: 1));
      expect(built, lessThan(40));
      expect(find.byType(LibrarySongRow, skipOffstage: false).evaluate().length, lessThan(20));
    });

    for (final textScale in [1.0, 1.3, 2.0]) {
      testWidgets(
        'titles of two lines above it, text $textScale: the place is right, and scrolling '
        'up never jumps',
        (tester) async {
          const place = MapListKind(MapKind('Blues'));
          await pumpList(tester, _big, openAt: place, textScale: textScale, titleOf: _longTitleOf);
          final top = tester.getTopLeft(headingOf(place)).dy;
          expect(top, moreOrLessEquals(barEnd(tester), epsilon: 1));
          await tester.pump();
          expect(
            tester.getTopLeft(headingOf(place)).dy,
            top,
            reason: 'it stays where it was shown',
          );

          // Whatever is on the screen moves as far as the finger does.
          final gesture = await tester.startGesture(const Offset(200, 400));
          await gesture.moveBy(const Offset(0, 30));
          await tester.pump();
          const step = 40.0;
          final list = position(tester);
          while (list.pixels > step) {
            final before = {
              for (final e in find.byType(SongRow).evaluate())
                (e.widget as SongRow).songId!: tester.getTopLeft(find.byWidget(e.widget)).dy,
            };
            await gesture.moveBy(const Offset(0, step));
            await tester.pump();
            var compared = 0;
            for (final e in find.byType(SongRow).evaluate()) {
              final was = before[(e.widget as SongRow).songId];
              if (was == null) continue;
              compared++;
              expect(
                tester.getTopLeft(find.byWidget(e.widget)).dy,
                moreOrLessEquals(was + step, epsilon: 0.1),
              );
            }
            expect(compared, greaterThan(0));
          }
          await gesture.up();
        },
      );

      testWidgets('a short last section, text $textScale: at the bar, or as far as the list goes', (
        tester,
      ) async {
        const place = MapListFailed();
        await pumpList(tester, _big, openAt: place, textScale: textScale, titleOf: _longTitleOf);
        final list = position(tester);
        final top = tester.getTopLeft(headingOf(place)).dy;
        // At the largest text the section fills the screen by itself.
        if (textScale == 2) {
          expect(top, moreOrLessEquals(barEnd(tester), epsilon: 1));
        } else {
          expect(top, greaterThan(barEnd(tester)));
          expect(list.pixels, moreOrLessEquals(list.maxScrollExtent, epsilon: 0.1));
        }
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(headingOf(place)).dy, top);
        expect(list.pixels, lessThanOrEqualTo(list.maxScrollExtent));
      });
    }

    testWidgets('a neighbourhood that is empty by now: the top', (tester) async {
      await pumpList(tester, _small, openAt: const MapListKind(MapKind('Rock')));
      expect(find.text(_l10n.mapListIntro).hitTestable(), findsOneWidget);
    });
  });

  testWidgets('Play and a tapped song give all songs of the kind, in the map\'s order', (
    tester,
  ) async {
    final backwards = _ids(1, 9).reversed.toList();
    await pumpList(tester, _map({MapKind('Pop'): backwards}, notYet: _ids(50, 6)));
    await tester.tap(find.byTooltip('Play Pop'));
    final (playedKind, playedIds) = playedKinds.single;
    expect(playedKind, MapKind('Pop'));
    expect(playedIds, backwards);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(_titleOf(backwards[2])));
    await tester.pump(const Duration(seconds: 1));
    await scrollTo(tester, find.text(_titleOf(51)));
    await tester.tap(find.text(_titleOf(51)));
    expect(
      [for (final (place, _, index) in playedSongs) (place, index)],
      [(const MapListKind(MapKind('Pop')), 2), (const MapListNotYet(), 1)],
    );
    expect([for (final (_, songIds, _) in playedSongs) songIds], [backwards, _ids(50, 6)]);
  });

  testWidgets('songs that could not be analysed have their own heading, last', (tester) async {
    await pumpList(
      tester,
      _map({MapKind('Pop'): _ids(1, 2)}, notYet: _ids(50, 2), failed: _ids(70, 3)),
    );
    final notYet = tester.getRect(find.text(_l10n.mapListNotYet));
    final failed = tester.getRect(find.text('Couldn’t be analysed · 3'));
    expect(failed.top, greaterThan(notYet.top));
    expect(find.text(_l10n.mapListFailedLine), findsOneWidget);
    expect(tester.getRect(find.text(_titleOf(51))).bottom, lessThan(failed.top));
    await scrollTo(tester, find.text(_titleOf(71)));
    await tester.tap(find.text(_titleOf(71)));
    expect(playedSongs.single.$1, const MapListFailed());
    expect(playedSongs.single.$2, _ids(70, 3));
  });

  testWidgets('selection and the menu work over section borders', (tester) async {
    await pumpList(tester, _small);
    await tester.tap(find.byTooltip(_l10n.songMoreFor(_titleOf(203))));
    expect(menus, [203]);
    await tester.pump(const Duration(seconds: 1));
    await tester.longPress(find.text(_titleOf(203)));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text(_titleOf(100)));
    await tester.tap(find.text(_titleOf(100)));
    await tester.pumpAndSettle();
    expect(selection(tester).selectedIds, [203, 100]);
    expect(playedSongs, isEmpty);
    // Select all takes what the page shows, never the songs behind "Show all".
    final shown = [..._ids(200, 4), ..._ids(100, 4), 300, 301, ..._ids(400, 4)];
    expect(selection(tester).listSongIds, shown);
    await tester.scrollUntilVisible(
      find.text('Show all 30 songs'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Show all 30 songs'));
    await tester.pumpAndSettle();
    expect(selection(tester).listSongIds, [..._ids(200, 30), ...shown.skip(4)]);
    expect(selection(tester).selectedIds, [203, 100]);
  });

  testWidgets('a song that moves to another kind, and the order stays while the list is open', (
    tester,
  ) async {
    await pumpList(tester, _small);
    await tester.tap(find.text('Show all 30 songs'));
    await tester.pump();
    // Song 200 moves to jazz, which gets bigger than the ballads; loud rock is new.
    map.value = _map({
      MapKind('Latin'): _ids(201, 3),
      MapKind('Jazz'): [200, ..._ids(100, 6)],
      MapKind('Rock'): _ids(204, 26),
    });
    await tester.pump();
    expect(await readAll(tester), [
      const MapListKind(MapKind('Latin')), 201, 202, 203, //
      const MapListKind(MapKind('Jazz')), 200, 100, 101, 102, 'button',
      const MapListKind(MapKind('Rock')), 204, 205, 206, 207, 'button',
    ]);
    // The ballads come back: still first, and still open.
    map.value = _small;
    await tester.pump();
    final all = await readAll(tester);
    expect(all.take(31), [const MapListKind(MapKind('Latin')), ..._ids(200, 30)]);
  });

  testWidgets('5,000 songs shown build only the rows on screen', (tester) async {
    final big = _map({MapKind('Latin'): _ids(1, 4000), MapKind('Rock'): _ids(5001, 1000)});
    await pumpList(tester, big, openAt: const MapListKind(MapKind('Rock')));
    expect(find.byType(SongRow, skipOffstage: false).evaluate().length, lessThan(30));
    position(tester).jumpTo(0);
    await tester.pump();
    await tester.tap(find.text('Show all 4,000 songs'));
    await tester.pump();
    expect(find.byType(SongRow, skipOffstage: false).evaluate().length, lessThan(30));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -5000));
    await tester.pump();
    expect(find.byType(SongRow, skipOffstage: false).evaluate().length, lessThan(30));
    expect(selection(tester).isActive, isFalse);
  });

  testWidgets('the scrollbar goes past a section of 4,000 songs and back to its heading', (
    tester,
  ) async {
    final big = _map({MapKind('Latin'): _ids(1, 4000), MapKind('Rock'): _ids(5001, 30)}, mixes: 2);
    await pumpList(tester, big);
    await tester.tap(find.text('Show all 4,000 songs'));
    await tester.pump();
    var built = 0;
    debugOnRebuildDirtyWidget = (element, _) => built += element.widget is LibrarySongRow ? 1 : 0;
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    await tester.showThumb(find.byType(CustomScrollView));
    final finger = await tester.takeThumb();
    await tester.moveThumb(finger, 700, steps: 30);
    debugOnRebuildDirtyWidget = null;
    expect(find.byType(MapListMixesLine), findsOneWidget);
    expect(built, lessThan(900));
    await tester.moveThumb(finger, -800, steps: 30);
    expect(position(tester).pixels, 0);
    final heading = find.byType(MapListHeading).first;
    expect(
      tester.getTopLeft(heading).dy,
      greaterThan(tester.getBottomLeft(find.byType(PageBar)).dy),
    );
    expect(find.text(_titleOf(1)), findsOneWidget);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('the song playing is marked', (tester) async {
    await pumpList(tester, _small, nowPlaying: 201);
    final marked = tester.widgetList<SongRow>(find.byType(SongRow)).where((r) => r.isNowPlaying);
    expect(marked.map((r) => r.songId), [201]);
  });

  testWidgets('200% text on a small phone: nothing overflows, everything can be tapped', (
    tester,
  ) async {
    await pumpList(tester, _big, size: const Size(360, 640), textScale: 2);
    for (var i = 0; i < 40; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pump();
      expect(tester.takeException(), isNull);
      for (final button in find.byType(MapListMoreButton).evaluate()) {
        final text = find.descendant(of: find.byWidget(button.widget), matching: find.byType(Text));
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: text, matching: find.byType(RichText)),
        );
        expect(paragraph.didExceedMaxLines, isFalse);
      }
    }
    expect(find.byType(MapListMixesLine).hitTestable(), findsOneWidget);
    position(tester).jumpTo(0);
    await tester.pump();
    await expectAccessibleTapTargets(tester);
  });

  testWidgets('screen readers get headings and buttons that say which songs they mean', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpList(tester, _small);
    expect(
      tester.getSemantics(find.text('Latin')),
      isSemantics(isHeader: true, label: 'Latin\n30 songs · All your songs of this kind'),
    );
    expect(find.bySemanticsLabel('Show all 30 songs, Latin'), findsOneWidget);
    expect(find.bySemanticsLabel('Show all 30 songs'), findsNothing);
    expect(
      tester.getSemantics(find.byTooltip('Play Latin')),
      isSemantics(isButton: true, tooltip: 'Play Latin', hasTapAction: true),
    );
    tester.semantics.tap(find.semantics.byLabel('Show all 30 songs, Latin'));
    await tester.pump();
    expect(find.text(_titleOf(204)), findsOneWidget);
    handle.dispose();
  });

  group('pictures', () {
    for (final variant in themeVariants) {
      for (final (name, openAt) in [
        ('top', null),
        ('at-not-yet', const MapListNotYet()),
        ('at-failed', const MapListFailed()),
        ('at-jazz', const MapListKind(MapKind('Jazz'))),
      ]) {
        testWidgets('$name ${variant.name}', (tester) async {
          await pumpList(
            tester,
            _big,
            openAt: openAt,
            textScale: variant.textScale,
            brightness: variant.brightness,
            nowPlaying: openAt == null ? _big.songIdsOf(MapKind('Latin'))[1] : null,
          );
          // The bar's veil fades in after the jump.
          await tester.pump(const Duration(seconds: 1));
          final page = tester.renderObject<RenderRepaintBoundary>(
            find
                .ancestor(of: find.byType(MaterialApp), matching: find.byType(RepaintBoundary))
                .first,
          );
          await tester.runAsync(() async {
            final image = await page.toImage(pixelRatio: 3);
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            File('$_pictureFolder/$name-${variant.name.replaceAll(RegExp('[ %]+'), '-')}.png')
              ..parent.createSync(recursive: true)
              ..writeAsBytesSync(png!.buffer.asUint8List());
          });
        });
      }
    }
  }, skip: _pictureFolder.isEmpty);
}
