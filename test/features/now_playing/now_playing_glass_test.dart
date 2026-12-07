import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/widgets/pressable.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/now_playing/cover_fit_layout.dart';
import 'package:music_player/features/now_playing/lyrics/lyrics_mode_layout.dart';
import 'package:music_player/features/now_playing/now_playing_controls.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/now_playing/snack_bar_place.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/glass/glass_test_kit.dart';
import '../../core/ui_test_kit.dart';
import 'now_playing_test_kit.dart';

/// Now playing's places and its glass, as in the design at 360 × 915 (status bar 36, gesture bar 20).
void main() {
  late AppDatabase db;
  late FakePlayerService player;

  setUpAll(loadAppFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester, {GlassEngine? engine, bool isReduced = false}) async {
    usePhoneWindow(tester, size: const Size(360, 915), pixelRatio: 1);
    tester.view.padding = const FakeViewPadding(top: 36, bottom: 20);
    tester.view.viewPadding = const FakeViewPadding(top: 36, bottom: 20);
    late List<int> ids;
    await tester.runAsync(() async => (db, ids) = await nowPlayingDatabase());
    player = idlePlayer();
    await player.setQueue([queueItem(ids[0], title: madeUpTitles[0])], playWhenReady: false);
    if (engine != null) await startEngine(tester, engine);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          tuningProvider.overrideWithValue(const Tuning()),
          playerServiceProvider.overrideWithValue(player),
          libraryServiceProvider.overrideWithValue(FakeLibraryService()),
          nowPlayingHostProvider.overrideWithValue(RecordingNowPlayingHost()),
          sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
        ],
        child: GlassHost(
          engine: engine,
          child: themedApp(const NowPlayingPage(), disableAnimations: isReduced),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
    player.dispose();
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('every part is where the design has it', (tester) async {
    await open(tester);
    expect(
      tester.getRect(find.byType(NowPlayingControls)),
      const Rect.fromLTWH(16, 689, 328, 72),
      reason: 'the capsule',
    );
    final play = tester.getRect(
      find.descendant(of: find.byType(NowPlayingControls), matching: find.byType(Pressable)),
    );
    expect((play.top, play.height), (685, 80));
    expect(play.width, moreOrLessEquals(90.3, epsilon: 0.1));
    expect(tester.getRect(find.byTooltip('More options')).topLeft, const Offset(296, 40));
    final cover = tester.getRect(
      find.descendant(of: find.byType(CoverFitLayout), matching: find.byType(RectReporter)),
    );
    expect(cover.size, const Size.square(312));
    expect(cover.center.dy, (100 + 472) / 2, reason: 'in the middle of its room');
    await finish(tester);
  });

  testWidgets('the song length bar: the line, a bold time while dragged, and the seek', (
    tester,
  ) async {
    await open(tester);
    final slider = tester.getRect(find.byType(GlassSlider));
    // The drop's centre runs over the line, from 24 to 336; the line's middle is at 641.
    expect((slider.left + 14, slider.right - 14, slider.center.dy), (24, 336, 641));
    FontWeight? weightOf(String time) => tester.widget<Text>(find.text(time)).style?.fontWeight;
    expect(weightOf('0:00'), isNot(FontWeight.w700));

    final finger = await tester.startGesture(const Offset(24, 641));
    await finger.moveTo(const Offset(180, 641));
    await tester.pump();
    expect(weightOf('1:40'), FontWeight.w700);
    expect(player.state.positionMs, 0, reason: 'nothing moves until the finger lifts');
    await finger.up();
    await settle(tester);
    expect(player.state.positionMs, closeTo(100000, 1000));
    expect(weightOf('1:40'), isNot(FontWeight.w700));

    await tester.tapAt(const Offset(258, 641));
    await settle(tester);
    expect(player.state.positionMs, closeTo(150000, 1000));
    await finish(tester);
  });

  testWidgets('a still player takes no new picture of itself', (tester) async {
    final engine = readyEngine();
    await open(tester, engine: engine);
    final controls = find.descendant(
      of: find.byType(NowPlayingControls),
      matching: find.byTooltip('Next'),
    );
    expect(paneOf(tester, controls).isDrawnAsGlass, isTrue);
    final scope = scopeOf(tester, controls);
    final pictures = scope.pictureCount;
    expect(pictures, greaterThan(0));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(scope.pictureCount, pictures);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  for (final isReduced in [false, true]) {
    testWidgets('Lyrics and back, with${isReduced ? 'out' : ''} animations', (tester) async {
      await open(tester, isReduced: isReduced);
      await tester.tap(find.text('Lyrics'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(LyricsModeLayout), findsOneWidget);
      await settle(tester);
      expect(
        tester.getRect(find.byType(NowPlayingControls)),
        const Rect.fromLTWH(16, 751, 328, 72),
      );
      await tester.tap(find.text('Lyrics'));
      await settle(tester);
      expect(find.byType(LyricsModeLayout), findsNothing);
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  }
}
