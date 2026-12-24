import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/app/wiring/player_wiring.dart' as wiring;
import 'package:music_player/core/delete/in_list_undo.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/data/database/app_database.dart' show SongsCompanion;
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_walk.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/music_map/inside/inside_view.dart';
import 'package:music_player/features/music_map/list/map_list_place.dart';
import 'package:music_player/features/music_map/list/map_list_view.dart';
import 'package:music_player/features/music_map/map_visit_request.dart';
import 'package:music_player/features/music_map/music_map_provider.dart';
import 'package:music_player/features/music_map/page/map_cards.dart';
import 'package:music_player/features/music_map/page/map_song_card.dart';
import 'package:music_player/features/music_map/page/map_stage.dart';
import 'package:music_player/features/music_map/page/music_map_route.dart';
import 'package:music_player/features/music_map/walk/map_walk_card.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/opening/now_playing_route.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_lists/library_songs.dart';

import '../core/ui_test_kit.dart';
import '../data/test_kit.dart' show seedPlay;
import '../features/player_bar/player_test_kit.dart';

final _l10n = AppLocalizationsEn();

/// Playing from the music map, with the app's real wiring over an in-memory library, and the way
/// back from "Playing from" in Now playing.
void main() {
  setUpAll(loadAppFonts);
  late PlayerHarness h;
  late _Kinds kinds;

  /// Songs by their number in the seeded library, in an order that no id order gives.
  const piano = [6, 2, 5];
  const pop = [7, 1];
  const metal = [3];
  const notYet = [0, 4];

  List<int> ids(List<int> numbers) => [for (final n in numbers) h.songIds[n]];

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  NavigatorState tab(MainTab tab) => h.container.read(tabNavigatorKeysProvider)[tab]!.currentState!;

  Future<void> openApp(WidgetTester tester, {int songCount = 8}) async {
    usePhoneWindow(tester, size: const Size(412, 1000));
    h = (await tester.runAsync(
      () => PlayerHarness.start(
        songCount: songCount,
        overrides: [
          ...wiring.playerOverrides(),
          ...featureActionOverrides(),
          aiEnabledProvider.overrideWithValue(true),
          sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
          songTrashServiceProvider.overrideWithValue(FakeSongTrashService()),
          musicMapProvider.overrideWith((ref) async {
            final byKind = ref.watch(_kindsProvider);
            final songs = await ref.watch(librarySongsProvider.future);
            final present = {for (final song in songs) song.id};
            List<int> only(List<int> numbers) => ids(numbers).where(present.contains).toList();
            return MusicMap(
              songIdsByKind: {
                for (final MapEntry(key: kind, value: numbers) in byKind.entries)
                  if (only(numbers) case final songIds when songIds.isNotEmpty) kind: songIds,
              },
              notYetSongIds: only(notYet),
              mixSongIds: const [],
            );
          }),
        ],
      ),
    ))!;
    kinds = h.container.read(_kindsProvider.notifier)
      ..change({
        MapKind('Classical'): piano,
        MapKind('Pop'): pop,
        MapKind('Rock---Heavy Metal'): metal,
      });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: MaterialApp(
          navigatorKey: h.container.read(rootNavigatorKeyProvider),
          theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: AppShell(
            tabRouteBuilder: (settings, {required tab, required rootScrollController}) =>
                MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => Scaffold(body: Center(child: Text('root of ${tab.name}'))),
                ),
          ),
        ),
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(h.dispose);
    });
    await settle(tester);
  }

  Future<void> openMap(WidgetTester tester, {String? openAt}) async {
    tab(MainTab.home).push(musicMapRoute(openAt: openAt));
    await settle(tester);
    expect(find.byType(MapStage), findsOneWidget);
  }

  Future<void> tapCover(WidgetTester tester, int songId) async {
    await tester.tap(find.byKey(ValueKey(songId)));
    await settle(tester);
  }

  Future<void> tapPlayingFrom(WidgetTester tester) async {
    h.container
        .read(rootNavigatorKeyProvider)
        .currentState!
        .push(
          NowPlayingRoute(
            builder: (_) => Scaffold(
              body: Consumer(
                builder: (context, ref, _) => TextButton(
                  onPressed: ref.watch(nowPlayingSessionProvider).canOpenList
                      ? () => ref.read(nowPlayingHostProvider).openPlayingList(context)
                      : null,
                  child: const Text('playing from'),
                ),
              ),
            ),
          ),
        );
    await settle(tester);
    await tester.tap(find.text('playing from'));
    await settle(tester);
    expect(find.text('playing from'), findsNothing, reason: 'the player closed');
  }

  void expectPlaying(MapKind kind, String name, List<int> songIds, {required int start}) {
    expect(h.queue, songIds);
    expect(h.player.state.currentSongId, start);
    expect(h.session.source, ListSource.mapKind);
    expect(h.session.listKey, kind.name);
    expect(h.session.listName, 'Music map · $name');
  }

  MapKind? openKind(WidgetTester tester) =>
      tester.widgetList<MapInsideBar>(find.byType(MapInsideBar)).firstOrNull?.kind;

  final card = find.descendant(of: find.byType(MapInsideFoot), matching: find.byType(IconButton));

  testWidgets('a cover plays that song; Play plays the neighbourhood from the start', (
    tester,
  ) async {
    await openApp(tester);
    await openMap(tester, openAt: 'Classical');
    await tapCover(tester, h.songIds[5]);
    // Without sound data the song plays alone.
    expectPlaying(MapKind('Classical'), 'Classical', ids([5]), start: h.songIds[5]);
    expect(tester.widget<InsideView>(find.byType(InsideView)).currentSongId, h.songIds[5]);
    expect(tester.widget<InsideView>(find.byType(InsideView)).isPlaying, isTrue);

    await tester.tap(find.byTooltip(_l10n.close).hitTestable());
    await settle(tester);
    await tester.tap(find.text(_l10n.mapListPlayKind('Classical')).hitTestable());
    await settle(tester);
    expectPlaying(MapKind('Classical'), 'Classical', ids(piano), start: h.songIds[6]);
  });

  testWidgets('a cover plays 40 songs: it, then songs that sound like it, no long mix', (
    tester,
  ) async {
    await openApp(tester, songCount: 90);
    const clusters = 2;
    const mixes = {7, 9, 11};
    await tester.runAsync(() async {
      await seedClusterEmbeddings(h, clusterCount: clusters);
      for (final id in ids([...mixes])) {
        await (h.db.update(h.db.songs)..where((song) => song.id.equals(id))).write(
          SongsCompanion(
            title: const Value('Study mix'),
            durationMs: Value(const Duration(hours: 1).inMilliseconds),
          ),
        );
      }
    });
    await openMap(tester, openAt: 'Classical');
    final songId = h.songIds[5];
    await tapCover(tester, songId);
    for (var i = 0; i < 20 && h.queue.length == 1; i++) {
      await settle(tester);
    }
    expect(h.queue, hasLength(40));
    expect(h.queue.toSet(), hasLength(40));
    expect(h.queue.toSet().intersection(ids([...mixes]).toSet()), isEmpty);
    // 45 songs are in its cluster, 3 of them long mixes.
    expect(clustersOf(h, h.queue, clusters).toSet(), {5 % clusters});
    expectPlaying(MapKind('Classical'), 'Classical', h.queue, start: songId);
    expect(h.queue.first, songId);
    expect(h.session.listSongIds, h.queue);
    expect(h.session.addedByYouSongIds, isEmpty);
    expect(h.session.addedToEndSongIds, isEmpty);
  });

  Finder nextLine() => find.text(_l10n.mapSongCardNext).hitTestable();

  testWidgets('in a small library the songs played last follow too, and the card says so', (
    tester,
  ) async {
    await openApp(tester);
    await tester.runAsync(() async {
      await seedClusterEmbeddings(h, clusterCount: 1);
      for (final (minutesAgo, id) in ids([0, 1, 3, 4, 5]).indexed) {
        await seedPlay(h.db, id, DateTime.now().subtract(Duration(minutes: 10 * minutesAgo + 10)));
      }
    });
    await openMap(tester, openAt: 'Classical');
    await tapCover(tester, h.songIds[2]);
    for (var i = 0; i < 20 && h.queue.length == 1; i++) {
      await settle(tester);
    }
    expect(h.queue.take(3), unorderedEquals(ids([2, 6, 7])));
    expect(h.queue.skip(3), ids([5, 4, 3, 1, 0]), reason: 'the longest ago first');
    await settle(tester);
    expect(nextLine(), findsOneWidget);

    await tester.runAsync(() => h.controller.playSongs(ids(pop), listName: 'Another list'));
    await settle(tester);
    expect(nextLine(), findsNothing);
  });

  testWidgets('the card does not promise similar songs when none follow or another list plays', (
    tester,
  ) async {
    await openApp(tester);
    await openMap(tester, openAt: 'Classical');
    // Without sound data the song plays alone.
    await tapCover(tester, h.songIds[6]);
    expect(find.byTooltip(_l10n.pause).hitTestable(), findsOneWidget);
    expect(nextLine(), findsNothing);
    // The same song starts the whole neighbourhood, which has the same key.
    await tester.runAsync(
      () => h.controller.playSongs(
        ids(piano),
        listName: 'Music map · Classical',
        source: ListSource.mapKind,
        listKey: 'Classical',
      ),
    );
    await settle(tester);
    expect(find.byTooltip(_l10n.pause).hitTestable(), findsOneWidget);
    expect(nextLine(), findsNothing);
    await tester.runAsync(() => h.controller.playSongs(ids([6, 1]), listName: 'Another list'));
    await settle(tester);
    expect(nextLine(), findsNothing);
  });

  testWidgets('the note opens the list at the songs that are not on the map yet', (tester) async {
    final handle = tester.ensureSemantics();
    await openApp(tester);
    await openMap(tester);
    final note = find.semantics.byLabel(RegExp(RegExp.escape(_l10n.mapSoFar(6, 8))));
    expect(note, isSemantics(isButton: true, hasTapAction: true));
    await tester.tap(find.byType(MapNote));
    await settle(tester);
    expect(tester.widget<MapListView>(find.byType(MapListView)).openAt, const MapListNotYet());
    handle.dispose();
  });

  testWidgets('the song card pauses its song, plays it again later and closes; no cover moves', (
    tester,
  ) async {
    await openApp(tester);
    await openMap(tester, openAt: 'Classical');
    final songId = h.songIds[2];
    final before = tester.getRect(find.byType(InsideView));
    final title = h.container.read(librarySongsByIdProvider).value![songId]!.title;
    expect(find.text(title).hitTestable(), findsNothing);
    await tapCover(tester, songId);
    expect(find.text(title).hitTestable(), findsOneWidget);
    expect(find.textContaining('· Classical').hitTestable(), findsOneWidget);
    expect(find.text(_l10n.mapListPlayKind('Classical')).hitTestable(), findsNothing);
    expect(tester.getRect(find.byType(InsideView)), before);

    await tester.tap(find.byTooltip(_l10n.pause).hitTestable());
    await settle(tester);
    expect(h.player.state.isPlaying, isFalse);
    await tester.tap(find.byTooltip(_l10n.play).hitTestable());
    await settle(tester);
    expect(h.player.state.isPlaying, isTrue);

    await tester.runAsync(() => h.controller.playSongs(ids(pop), listName: 'Another list'));
    await settle(tester);
    await tester.tap(find.byTooltip(_l10n.play).hitTestable());
    await settle(tester);
    expectPlaying(MapKind('Classical'), 'Classical', [songId], start: songId);

    await tester.tap(find.byTooltip(_l10n.close).hitTestable());
    await settle(tester);
    expect(find.text(title).hitTestable(), findsNothing);
    expect(find.text(_l10n.mapListPlayKind('Classical')).hitTestable(), findsOneWidget);
  });

  testWidgets(
    '"Playing from" opens the map at the neighbourhood; Back leads to the town, then out',
    (tester) async {
      await openApp(tester);
      await openMap(tester, openAt: 'Pop');
      await tapCover(tester, h.songIds[1]);
      tab(MainTab.home).popUntil((route) => route.isFirst);
      h.container.read(currentTabProvider.notifier).select(MainTab.library);
      await settle(tester);

      await tapPlayingFrom(tester);
      expect(h.container.read(currentTabProvider), MainTab.home);
      expect(openKind(tester), MapKind('Pop'));
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(openKind(tester), isNull);
      expect(find.byType(MapStage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text('root of home').hitTestable(), findsOneWidget);
    },
  );

  testWidgets('"Playing from" leads an open map to the neighbourhood, each time', (tester) async {
    await openApp(tester);
    await openMap(tester, openAt: 'Classical');
    await tapCover(tester, h.songIds[6]);
    final stage = tester.state(find.byType(MapStage));
    for (final isInAnotherTab in [false, true, false]) {
      await tester.tap(find.byTooltip(_l10n.back).hitTestable());
      await settle(tester);
      expect(openKind(tester), isNull);
      if (isInAnotherTab) h.container.read(currentTabProvider.notifier).select(MainTab.library);
      await tapPlayingFrom(tester);
      expect(openKind(tester), MapKind('Classical'), reason: 'another tab: $isInAnotherTab');
      expect(tester.state(find.byType(MapStage)), same(stage), reason: 'the same page');
      expect(h.container.read(currentTabProvider), MainTab.home);
    }

    // Also out of another neighbourhood.
    await tester.runAsync(
      () => h.controller.playSongs(
        ids(pop),
        listName: 'Music map · Pop',
        source: ListSource.mapKind,
        listKey: 'Pop',
      ),
    );
    await tapPlayingFrom(tester);
    expect(openKind(tester), MapKind('Pop'));
  });

  testWidgets('"Playing from" a part without a place opens its kind, without songs the town', (
    tester,
  ) async {
    await openApp(tester);
    await openMap(tester, openAt: 'Rock---Heavy Metal');
    await tapCover(tester, h.songIds[3]);
    tab(MainTab.home).popUntil((route) => route.isFirst);
    kinds.change({MapKind('Classical'): piano, MapKind('Rock'): metal});
    await tapPlayingFrom(tester);
    expect(openKind(tester), MapKind('Rock'));

    tab(MainTab.home).popUntil((route) => route.isFirst);
    kinds.change({MapKind('Classical'): piano});
    await tapPlayingFrom(tester);
    expect(find.byType(MapStage), findsOneWidget);
    expect(openKind(tester), isNull);
  });

  testWidgets('a neighbourhood that empties takes the song card along', (tester) async {
    await openApp(tester);
    await openMap(tester, openAt: 'Rock---Heavy Metal');
    await tapCover(tester, h.songIds[3]);
    expect(card.hitTestable(), findsWidgets);
    kinds.change({MapKind('Classical'): piano});
    await settle(tester);
    expect(find.byType(MapInsideFoot), findsNothing);
    expect(find.text(_l10n.mapTapHint).hitTestable(), findsOneWidget);
    expect(h.player.state.currentSongId, h.songIds[3], reason: 'the song plays on');
  });

  testWidgets('the list plays its sections; Back leads to the map as it was', (tester) async {
    await openApp(tester);
    await openMap(tester, openAt: 'Classical');
    await tester.tap(find.byTooltip(_l10n.mapShowAsList));
    await settle(tester);
    expect(find.byType(MapListView), findsOneWidget);
    Finder row(int songId) => find.byWidgetPredicate((w) => w is SongRow && w.songId == songId);

    await tester.tap(find.byTooltip(_l10n.mapListPlayKind('Pop')));
    await settle(tester);
    expectPlaying(MapKind('Pop'), 'Pop', ids(pop), start: h.songIds[7]);
    await tester.tap(row(h.songIds[5]));
    await settle(tester);
    expectPlaying(MapKind('Classical'), 'Classical', ids(piano), start: h.songIds[5]);

    await tester.ensureVisible(row(h.songIds[4]));
    await tester.tap(row(h.songIds[4]));
    await settle(tester);
    expect(h.queue, ids(notYet));
    expect(h.player.state.currentSongId, h.songIds[4]);
    expect(h.session.listName, 'Music map · Not on the map yet');
    expect(h.container.read(nowPlayingSessionProvider).canOpenList, isFalse);

    await tester.tap(find.byTooltip(_l10n.mapShowAsMap));
    await settle(tester);
    expect(find.byType(MapListView), findsNothing);
    expect(openKind(tester), MapKind('Classical'));
  });

  MapWalk? shownWalk(WidgetTester tester) =>
      tester.widgetList<MapWalkCard>(find.byType(MapWalkCard)).firstOrNull?.walk;

  /// Classical, Pop, then Classical again, with the sheet.
  Future<void> makeWalk(WidgetTester tester) async {
    await tester.tap(find.text(_l10n.mapWalkButton).hitTestable());
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(_l10n.mapDrawChooseFromList).hitTestable());
    await settle(tester);
    for (final kind in ['Classical', 'Pop', 'Classical']) {
      final tile = find.bySemanticsLabel(RegExp('^Add $kind'));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await settle(tester);
    }
    await tester.tap(find.text(_l10n.mapWalkStart));
    await settle(tester);
  }

  /// Six and two are the most played of Classical; its third song is the second visit's.
  List<int> walkSongs() => ids([6, 2, 7, 1, 5]);

  testWidgets('a walk: the sheet makes it, Play plays it, Clear takes it away and Undo back', (
    tester,
  ) async {
    await openApp(tester);
    await openMap(tester);
    await makeWalk(tester);
    expect(shownWalk(tester)!.listKey, 'Classical|Pop|Classical');
    expect(shownWalk(tester)!.songIds, walkSongs());
    expect(find.text(_l10n.mapWalkButton).hitTestable(), findsNothing);

    await tester.tap(find.text(_l10n.play).hitTestable());
    await settle(tester);
    expect(h.queue, walkSongs());
    expect(h.player.state.currentSongId, walkSongs().first);
    expect(h.session.source, ListSource.mapWalk);
    expect(h.session.listKey, 'Classical|Pop|Classical');
    expect(h.session.listName, 'Your walk on the map');

    await tester.tap(find.byTooltip(_l10n.mapWalkClear).hitTestable());
    await settle(tester);
    expect(shownWalk(tester), isNull);
    await tester.tap(find.text(_l10n.undo));
    await settle(tester);
    expect(shownWalk(tester)!.songIds, walkSongs());
  });

  testWidgets('a cover of the shown walk plays the walk from there, another one similar songs', (
    tester,
  ) async {
    await openApp(tester);
    kinds.change({MapKind('Classical'): piano, MapKind('Pop'): pop, MapKind('Rock'): metal});
    await openMap(tester);
    await makeWalk(tester);
    h.container.read(mapVisitRequestProvider.notifier).request('Classical');
    await settle(tester);
    await tapCover(tester, h.songIds[2]);
    expect(h.queue, walkSongs());
    expect(h.player.state.currentSongId, h.songIds[2]);
    expect(h.session.source, ListSource.mapWalk);
    expect(h.session.listKey, 'Classical|Pop|Classical');
    expect(h.session.listName, 'Your walk on the map');
    expect(find.byTooltip(_l10n.pause).hitTestable(), findsOneWidget);
    expect(nextLine(), findsNothing);

    h.container.read(mapVisitRequestProvider.notifier).request('Rock');
    await settle(tester);
    await tapCover(tester, h.songIds[3]);
    expectPlaying(MapKind('Rock'), 'Rock', ids(metal), start: h.songIds[3]);
  });

  testWidgets('"Playing from" a walk brings it back: map closed, in a neighbourhood, other tab', (
    tester,
  ) async {
    await openApp(tester);
    await openMap(tester);
    await makeWalk(tester);
    await tester.tap(find.text(_l10n.play).hitTestable());
    await settle(tester);

    tab(MainTab.home).popUntil((route) => route.isFirst);
    await settle(tester);
    await tapPlayingFrom(tester);
    expect(shownWalk(tester)!.stops.map((s) => s.songIds), [
      ids([6, 2]),
      ids([7, 1]),
      ids([5]),
    ]);

    for (final isInAnotherTab in [false, true]) {
      await tester.tap(find.byTooltip(_l10n.mapWalkClear).hitTestable());
      await settle(tester);
      h.container.read(mapVisitRequestProvider.notifier).request('Classical');
      await settle(tester);
      expect(openKind(tester), MapKind('Classical'));
      if (isInAnotherTab) h.container.read(currentTabProvider.notifier).select(MainTab.library);
      await tapPlayingFrom(tester);
      expect(openKind(tester), isNull, reason: 'another tab: $isInAnotherTab');
      expect(shownWalk(tester)?.songIds, walkSongs(), reason: 'another tab: $isInAnotherTab');
    }
  });

  testWidgets('a walk that starts at a style opens as a walk, not at its genre', (tester) async {
    await openApp(tester);
    kinds.change({MapKind('Rock'): metal, MapKind('Pop'): pop});
    await tester.runAsync(
      () => h.controller.playSongs(
        ids([3, 7, 1]),
        listName: _l10n.mapWalkPlayingFrom,
        source: ListSource.mapWalk,
        listKey: 'Rock---Heavy Metal|Pop',
      ),
    );
    await tapPlayingFrom(tester);
    expect(openKind(tester), isNull);
    expect(shownWalk(tester)!.stops.map((s) => s.kind.name), ['Rock', 'Pop']);

    // Also when the map shows already, and when a tag fix has emptied one of its places.
    kinds.change({
      MapKind('Pop'): [...pop, ...metal],
    });
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(shownWalk(tester), isNotNull);
    await tapPlayingFrom(tester);
    expect(tester.takeException(), isNull);
    expect(shownWalk(tester), isNull);
    expect(find.byType(MapStage), findsOneWidget);
  });

  testWidgets('a walk after a restart: Playing from shows it with its songs', (tester) async {
    await openApp(tester);
    await openMap(tester);
    await makeWalk(tester);
    await tester.tap(find.text(_l10n.play).hitTestable());
    await settle(tester);
    tab(MainTab.home).popUntil((route) => route.isFirst);
    // As when the app starts again: the player holds the queue, and the saved session comes back.
    h.container.invalidate(playerControllerProvider);
    expect(h.session.source, isNot(ListSource.mapWalk));
    await settle(tester);
    expect(h.session.source, ListSource.mapWalk);
    await tapPlayingFrom(tester);
    expect(shownWalk(tester)!.songIds, walkSongs());
  });

  testWidgets('Save as playlist: a free name, the songs in order, and Undo', (tester) async {
    await openApp(tester);
    final playlists = h.container.read(playlistRepositoryProvider);
    await tester.runAsync(() => playlists.create('walk from classical and back'));
    await openMap(tester);
    await makeWalk(tester);
    // Two quick taps open one sheet.
    final save = tester.getCenter(find.text(_l10n.mapWalkSave).hitTestable());
    await tester.tapAt(save);
    await tester.tapAt(save);
    await settle(tester);
    expect(find.text('The 5 songs along your walk go in, in the same order.'), findsOneWidget);
    expect(find.text('Walk from Classical and back 2'), findsOneWidget);
    await tester.tap(find.text(_l10n.playlistsCreate));
    await settle(tester);

    Future<List<String>> names() async => (await tester.runAsync(playlists.allNames))!;
    expect(await names(), contains('Walk from Classical and back 2'));
    final songIds = await tester.runAsync(() async {
      final all = await playlists.watchPlaylists().first;
      final id = all.firstWhere((p) => p.playlist.name.endsWith(' 2')).playlist.id;
      return [for (final entry in await playlists.entries(id)) entry.songId];
    });
    expect(songIds, walkSongs());
    expect(find.textContaining('Walk from Classical and back 2'), findsOneWidget);
    await tester.tap(find.text(_l10n.undo));
    await settle(tester);
    expect(await names(), ['walk from classical and back']);
    expect(shownWalk(tester), isNotNull);
  });

  testWidgets('a delete from the list\'s menu shows its Undo there, also for the last song', (
    tester,
  ) async {
    await openApp(tester);
    kinds.change({MapKind('Rock---Heavy Metal'): metal});
    await openMap(tester);
    await tester.tap(find.byTooltip(_l10n.mapShowAsList));
    await settle(tester);
    final song = find.byWidgetPredicate((w) => w is SongRow && w.songId == h.songIds[3]);
    await tester.tap(find.byTooltip(_l10n.songMoreFor(tester.widget<SongRow>(song).title)));
    await settle(tester);
    await tester.tap(find.text(_l10n.deleteFromPhone));
    await settle(tester);
    expect(song, findsNothing);
    expect(find.byType(InListUndoStrip), findsOneWidget);
    await tester.tap(
      find.descendant(of: find.byType(InListUndoStrip), matching: find.text(_l10n.undo)),
    );
    await settle(tester);
    expect(song, findsOneWidget);
  });
}

final _kindsProvider = NotifierProvider<_Kinds, Map<MapKind, List<int>>>(_Kinds.new);

/// The songs of the made-up map, by their number in the seeded library.
class _Kinds extends Notifier<Map<MapKind, List<int>>> {
  @override
  Map<MapKind, List<int>> build() => const {};

  void change(Map<MapKind, List<int>> kinds) => state = kinds;
}
