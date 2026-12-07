import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/cover_flight/cover_place.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/features/now_playing/now_playing_cover.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/now_playing/now_playing_title.dart';
import 'package:music_player/features/now_playing/opening/flying_cover.dart';
import 'package:music_player/features/now_playing/opening/opening_part.dart';
import 'package:music_player/features/player_bar/player_bar.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import 'now_playing_test_kit.dart';

/// Opening and closing Now playing: the cover's flight from and to the mini player.
void main() {
  late AppDatabase db;
  late FakePlayerService player;
  late ProviderContainer container;

  setUpAll(loadAppFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// A page with the mini player at the bottom, unless [isMiniHidden].
  Future<void> start(
    WidgetTester tester, {
    bool isReduced = false,
    bool isMiniHidden = false,
  }) async {
    const padding = FakeViewPadding(top: 36, bottom: 20);
    usePhoneWindow(tester, size: const Size(360, 800), pixelRatio: 1);
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    late List<int> ids;
    await tester.runAsync(() async => (db, ids) = await nowPlayingDatabase());
    player = idlePlayer();
    await player.setQueue([
      for (var i = 0; i < 2; i++) queueItem(ids[i], title: madeUpTitles[i]),
    ], playWhenReady: false);
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        tuningProvider.overrideWithValue(const Tuning()),
        playerServiceProvider.overrideWithValue(player),
        libraryServiceProvider.overrideWithValue(FakeLibraryService()),
        nowPlayingHostProvider.overrideWithValue(RecordingNowPlayingHost()),
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(
          Builder(
            builder: (context) => Stack(
              children: [
                const Center(child: Text('Behind')),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 100,
                  child: Offstage(
                    offstage: isMiniHidden,
                    child: PlayerBar(
                      onOpen: () => Navigator.of(context).push(NowPlayingPage.route()),
                    ),
                  ),
                ),
              ],
            ),
          ),
          disableAnimations: isReduced,
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> finish(WidgetTester tester) async {
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.runAsync(db.close);
    player.dispose();
    await tester.pump(const Duration(seconds: 5));
  }

  NavigatorState root(WidgetTester tester) => tester.state(find.byType(Navigator).first);
  CoverPlace mini() => container.read(miniCoverPlaceProvider);

  /// The cover in the air, or null.
  Rect? flying(WidgetTester tester) {
    final cover = find.descendant(
      of: find.byType(FlyingCover),
      matching: find.byType(NowPlayingCover),
    );
    return cover.evaluate().isEmpty ? null : tester.getRect(cover);
  }

  Rect miniCover(WidgetTester tester) => tester.getRect(
    find.descendant(
      of: find.byType(MiniPlayer, skipOffstage: false),
      matching: find.byType(CoverPlaceBox, skipOffstage: false),
      skipOffstage: false,
    ),
  );
  Rect bigCover(WidgetTester tester) => tester.getRect(find.byType(NowPlayingBigCover));

  void expectNear(Rect? actual, Rect expected, {double within = 1, String? reason}) {
    expect(actual, isNotNull, reason: reason);
    for (final (a, b) in [
      (actual!.left, expected.left),
      (actual.top, expected.top),
      (actual.width, expected.width),
      (actual.height, expected.height),
    ]) {
      expect(a, moreOrLessEquals(b, epsilon: within), reason: '$reason: $actual, not $expected');
    }
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text(madeUpTitles[0]));
    await settle(tester);
    expect(find.byType(NowPlayingPage), findsOneWidget);
    expect(flying(tester), isNull);
  }

  /// After closing: the page is gone and the mini player has its cover.
  void expectClosed(WidgetTester tester) {
    expect(find.byType(NowPlayingPage), findsNothing);
    expect(mini().isHidden, isFalse, reason: 'the mini cover shows');
  }

  testWidgets('opening: the mini cover grows into the big one, the parts follow', (tester) async {
    await start(tester);
    final from = miniCover(tester);
    expect(from.size, const Size.square(48));
    await tester.tap(find.text(madeUpTitles[0]));
    await tester.pump();
    expectNear(flying(tester), from, reason: 'starts at the mini player');
    await tester.pump(const Duration(milliseconds: 100));
    final underway = flying(tester)!;
    expect(underway.width, greaterThan(60));
    expect(underway.width, lessThan(bigCover(tester).width));
    expect(mini().isHidden, isTrue);
    expect(find.text('Behind'), findsOneWidget, reason: 'the page behind still shows');
    double opacityOf(Type part) => tester
        .widget<Opacity>(
          find
              .descendant(
                of: find.ancestor(of: find.byType(part), matching: find.byType(OpeningPart)).first,
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;
    expect(opacityOf(NowPlayingTitle), 0, reason: 'the title waits 150 ms');
    await tester.pump(const Duration(milliseconds: 280));
    expectNear(flying(tester), bigCover(tester), within: 2, reason: 'lands on the big cover');
    expect(opacityOf(NowPlayingTitle), greaterThan(0.5));
    await tester.pump(const Duration(milliseconds: 30));
    expect(flying(tester), isNull);
    await settle(tester);
    expect(find.text('Behind'), findsNothing, reason: 'covered pages are not drawn');
    expect(opacityOf(NowPlayingTitle), 1);
    await finish(tester);
  });

  for (final (name, close) in <(String, Future<void> Function(WidgetTester))>[
    ('the button', (tester) => tester.tap(find.byTooltip('Close Now playing'))),
    ('Back', (tester) => tester.binding.handlePopRoute()),
  ]) {
    testWidgets('closing by $name: the cover flies back', (tester) async {
      await start(tester);
      await open(tester);
      final from = bigCover(tester);
      await close(tester);
      await tester.pump();
      expectNear(flying(tester), from, reason: 'starts at the big cover');
      await tester.pump(const Duration(milliseconds: 100));
      expect(flying(tester)!.width, lessThan(from.width));
      await tester.pump(const Duration(milliseconds: 280));
      expectNear(flying(tester), miniCover(tester), within: 3, reason: 'lands in the mini player');
      await settle(tester);
      expectClosed(tester);
      await finish(tester);
    });
  }

  testWidgets('dragged down a little it springs back, and covers the pages again', (tester) async {
    await start(tester);
    await open(tester);
    final rest = bigCover(tester);
    final finger = await tester.startGesture(rest.center);
    await finger.moveBy(const Offset(0, 30));
    await finger.moveBy(const Offset(0, 80));
    await tester.pump();
    expect(bigCover(tester).top, greaterThan(rest.top + 60));
    expect(find.text('Behind'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await finger.moveBy(const Offset(0, -10));
    await tester.pump(const Duration(seconds: 1));
    await finger.up();
    await settle(tester);
    expect(bigCover(tester), rest);
    expect(find.text('Behind'), findsNothing);
    await finish(tester);
  });

  testWidgets('dragged far it closes, and the cover flies from where it is', (tester) async {
    await start(tester);
    await open(tester);
    final rest = bigCover(tester);
    final finger = await tester.startGesture(rest.center);
    await finger.moveBy(const Offset(0, 30));
    await finger.moveBy(const Offset(0, 200));
    await tester.pump(const Duration(seconds: 1));
    final from = bigCover(tester);
    expect(from.top, greaterThan(rest.top + 140));
    await finger.up();
    await tester.pump();
    expectNear(flying(tester), from, reason: 'starts where the finger left it');
    await settle(tester);
    expectClosed(tester);
    await finish(tester);
  });

  testWidgets('closed half-way through opening, the cover turns round where it is', (tester) async {
    await start(tester);
    await tester.tap(find.text(madeUpTitles[0]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(); // The song's tags are in, and the big cover has its size.
    final underway = flying(tester)!;
    await tester.binding.handlePopRoute();
    await tester.pump();
    expectNear(flying(tester), underway, reason: 'no jump');
    await tester.pump(const Duration(milliseconds: 100));
    expect(flying(tester)!.width, lessThan(underway.width));
    await settle(tester);
    expectClosed(tester);
    await finish(tester);
  });

  testWidgets('opened again while it closes, there is one cover in the air', (tester) async {
    await start(tester);
    await open(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final underway = flying(tester)!;
    root(tester).push(NowPlayingPage.route()).ignore();
    await tester.pump();
    expectNear(flying(tester), underway, reason: 'the new flight takes over');
    await settle(tester);
    expect(find.byType(NowPlayingPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expectClosed(tester);
    await finish(tester);
  });

  testWidgets('a route that is removed in mid-air leaves nothing hidden', (tester) async {
    await start(tester);
    final route = NowPlayingPage.route();
    root(tester).push(route).ignore();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(mini().isHidden, isTrue);
    root(tester).removeRoute(route);
    await tester.pump();
    expectClosed(tester);
    await finish(tester);
  });

  testWidgets('"Remove animations": a plain fade, nothing flies or moves', (tester) async {
    await start(tester, isReduced: true);
    await tester.tap(find.text(madeUpTitles[0]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(flying(tester), isNull);
    expect(mini().isHidden, isFalse);
    final title = tester.getRect(find.byType(NowPlayingTitle));
    await tester.pump(const Duration(milliseconds: 110));
    expect(tester.getRect(find.byType(NowPlayingTitle)).left, title.left);
    expect(find.text('Behind'), findsNothing, reason: 'open after 200 ms');
    await settle(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(flying(tester), isNull);
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pump();
    expectClosed(tester);
    await finish(tester);
  });

  testWidgets('with the mini player put away the page only fades', (tester) async {
    await start(tester, isMiniHidden: true);
    root(tester).push(NowPlayingPage.route()).ignore();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(NowPlayingPage), findsOneWidget);
    expect(flying(tester), isNull);
    await settle(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(flying(tester), isNull, reason: 'nowhere to land');
    await settle(tester);
    expect(find.byType(NowPlayingPage), findsNothing);
    await finish(tester);
  });

  testWidgets('over a sheet the page only fades', (tester) async {
    await start(tester);
    showModalBottomSheet<void>(
      context: tester.element(find.text('Behind')),
      builder: (_) => const Text('A sheet'),
    ).ignore();
    await settle(tester);
    root(tester).push(NowPlayingPage.route()).ignore();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(flying(tester), isNull);
    await settle(tester);
    await finish(tester);
  });

  testWidgets('in lyrics mode the cover flies to its small place, and a drag closes', (
    tester,
  ) async {
    await start(tester);
    root(tester).push(NowPlayingPage.route(startsInLyrics: true)).ignore();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(flying(tester), isNotNull);
    await tester.pump(const Duration(milliseconds: 285));
    expect(flying(tester)!.width, moreOrLessEquals(64, epsilon: 1));
    await settle(tester);
    final finger = await tester.startGesture(tester.getCenter(find.byType(NowPlayingTitle)));
    await finger.moveBy(const Offset(0, 30));
    await finger.moveBy(const Offset(0, 200));
    await tester.pump(const Duration(seconds: 1));
    await finger.up();
    await settle(tester);
    expectClosed(tester);
    await finish(tester);
  });

  testWidgets('a song that changed while it was open flies back with its own cover', (
    tester,
  ) async {
    await start(tester);
    await open(tester);
    await player.skipToNext();
    await settle(tester);
    expect(find.text(madeUpTitles[1]), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final cover = tester.widget<NowPlayingCover>(
      find.descendant(of: find.byType(FlyingCover), matching: find.byType(NowPlayingCover)),
    );
    expect(cover.songId, player.state.currentSongId);
    await settle(tester);
    expectClosed(tester);
    expect(find.text(madeUpTitles[1]), findsOneWidget);
    await finish(tester);
  });

  testWidgets('with no song left it closes without a flight', (tester) async {
    await start(tester);
    await open(tester);
    await player.setQueue([], playWhenReady: false);
    await settle(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(flying(tester), isNull);
    await settle(tester);
    expect(find.byType(NowPlayingPage), findsNothing);
    await finish(tester);
  });

  testWidgets('a page opened on top in mid-air: Now playing is whole afterwards', (tester) async {
    await start(tester);
    await tester.tap(find.text(madeUpTitles[0]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    root(
      tester,
    ).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('On top')))).ignore();
    await settle(tester);
    expect(find.text('On top'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(flying(tester), isNull);
    final from = bigCover(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expectNear(flying(tester), from);
    await settle(tester);
    expectClosed(tester);
    await finish(tester);
  });

  testWidgets('turned sideways while open, the cover lands where the mini player is now', (
    tester,
  ) async {
    await start(tester);
    await open(tester);
    tester.view.physicalSize = const Size(891, 411);
    tester.view.padding = const FakeViewPadding(left: 40, top: 24);
    tester.view.viewPadding = const FakeViewPadding(left: 40, top: 24);
    await settle(tester);
    final from = bigCover(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expectNear(flying(tester), from);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 280));
    expectNear(flying(tester), miniCover(tester), within: 3);
    await settle(tester);
    expectClosed(tester);
    await finish(tester);
  });
}
