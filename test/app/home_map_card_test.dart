import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/analysis/analysis_wiring.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/app/wiring/player_wiring.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/home/home_page.dart';
import 'package:music_player/features/music_map/home_card/music_map_home_card.dart';
import 'package:music_player/features/music_map/music_map_provider.dart';
import 'package:music_player/features/music_map/page/map_stage.dart';
import 'package:music_player/features/music_map/page/music_map_page.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/platform/fake_analysis_job_service.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_lists/library_tags.dart';

import '../core/ui_test_kit.dart';
import '../data/test_kit.dart';

/// Whether the AI features are on, to switch while Home is open.
class _AiSwitch extends Notifier<bool> {
  @override
  bool build() => true;

  void turn({required bool on}) => state = on;
}

final _aiSwitchProvider = NotifierProvider<_AiSwitch, bool>(_AiSwitch.new);

/// Home's card of the music map with the app's real wiring over an in-memory library.
void main() {
  setUpAll(loadAppFonts);
  late ProviderContainer container;
  late ScrollController scroll;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openHome(
    WidgetTester tester, {
    bool isAiOn = true,
    List<Override> overrides = const [],
  }) async {
    // Lower than Home, so it scrolls.
    usePhoneWindow(tester, size: const Size(412, 460));
    final db = inMemoryDatabase();
    addTearDown(db.close);
    final player = FakePlayerService();
    addTearDown(player.dispose);
    scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.runAsync(() async {
      final ids = await seedSongs(db, [for (var id = 101; id <= 106; id++) scannedSong(id)]);
      for (final id in ids) {
        await seedAnalysis(
          db,
          id,
          embedding: axisEmbedding(0, Random(1)),
          source: AnalysisSource.phone,
        );
      }
    });
    container = ProviderContainer(
      overrides: [
        ...playerOverrides(),
        ...featureActionOverrides(),
        ...analysisOverrides(),
        aiEnabledProvider.overrideWith((ref) => ref.watch(_aiSwitchProvider)),
        analysisJobServiceProvider.overrideWithValue(FakeAnalysisJobService()),
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
        initialAppSettingsProvider.overrideWithValue(const AppSettings(isOnboardingFinished: true)),
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
        playerServiceProvider.overrideWithValue(player),
        songRescueServiceProvider.overrideWithValue(FakeSongRescueService()),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    container.read(_aiSwitchProvider.notifier).turn(on: isAiOn);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(HomePage(scrollController: scroll), disableAnimations: true),
      ),
    );
    await settle(tester);
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await settle(tester);
  }

  Future<void> closeAll(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(seconds: 1));
  }

  final card = find.byType(MusicMapHomeCard);

  testWidgets('a tap opens the map; Back returns to the same scroll place', (tester) async {
    await openHome(tester);
    final place = scroll.offset;
    expect(place, greaterThan(0));

    await tester.tap(card);
    await settle(tester);
    expect(find.byType(MapStage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(MusicMapPage), findsNothing);
    expect(card.hitTestable(), findsOneWidget);
    expect(scroll.offset, place);
    await closeAll(tester);
  });

  testWidgets('Home with the card reads neither the map nor the tags of the songs', (tester) async {
    final reads = <String>[];
    Never fail(String what) {
      reads.add(what);
      throw StateError('Home must not read $what');
    }

    await openHome(
      tester,
      overrides: [
        musicMapProvider.overrideWith((ref) => fail('the map')),
        libraryTagsProvider.overrideWith((ref) => fail('the tags')),
      ],
    );
    expect(card, findsOneWidget);
    expect(reads, isEmpty);

    // The page does read them: the test can fail.
    await tester.tap(card);
    await settle(tester);
    expect(reads, contains('the map'));
    await closeAll(tester);
  });

  testWidgets('the card comes and goes with the AI switch while Home is open', (tester) async {
    await openHome(tester, isAiOn: false);
    expect(card, findsNothing);

    container.read(_aiSwitchProvider.notifier).turn(on: true);
    await settle(tester);
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await settle(tester);
    expect(card, findsOneWidget);
    expect(find.textContaining('Your music as a little town'), findsOneWidget);

    container.read(_aiSwitchProvider.notifier).turn(on: false);
    await settle(tester);
    expect(card, findsNothing);
    await closeAll(tester);
  });
}
