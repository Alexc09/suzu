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
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/music_map/inside/inside_view.dart';
import 'package:music_player/features/music_map/list/map_list_place.dart';
import 'package:music_player/features/music_map/list/map_list_view.dart';
import 'package:music_player/features/music_map/music_map_provider.dart';
import 'package:music_player/features/music_map/page/map_cards.dart';
import 'package:music_player/features/music_map/page/map_song_card.dart';
import 'package:music_player/features/music_map/page/map_stage.dart';
import 'package:music_player/features/music_map/page/music_map_route.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/opening/now_playing_route.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_lists/library_songs.dart';

import '../core/ui_test_kit.dart';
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
