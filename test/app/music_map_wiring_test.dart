import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/analysis/analysis_wiring.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/wiring/feature_actions.dart';
import 'package:music_player/app/wiring/player_wiring.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/music_map/inside/round_button.dart';
import 'package:music_player/features/music_map/page/map_stage.dart';
import 'package:music_player/features/music_map/page/music_map_page.dart';
import 'package:music_player/features/music_map/page/music_map_route.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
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

final _l10n = AppLocalizationsEn();
const _miniPlayerKey = ValueKey('mini player');

/// The page "Music map" with the app's real wiring over an in-memory library and a fake Android.
void main() {
  setUpAll(loadAppFonts);
  late AppDatabase db;
  late FakeAnalysisJobService job;
  late FakeLibraryService library;
  late ProviderContainer container;

  /// Six songs, of which the first [analysed] have tags.
  Future<void> open(
    WidgetTester tester, {
    required AppSettings settings,
    int analysed = 0,
    List<Override> overrides = const [],
  }) async {
    usePhoneWindow(tester);
    db = inMemoryDatabase();
    addTearDown(db.close);
    job = FakeAnalysisJobService();
    library = FakeLibraryService();
    final player = FakePlayerService();
    addTearDown(player.dispose);
    await tester.runAsync(() async {
      final ids = await seedSongs(db, [for (var id = 101; id <= 106; id++) scannedSong(id)]);
      for (final id in ids.take(analysed)) {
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
        aiEnabledProvider.overrideWith(
          (ref) => ref.watch(appSettingsProvider.select((settings) => settings.isAiEnabled)),
        ),
        analysisJobServiceProvider.overrideWithValue(job),
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
        initialAppSettingsProvider.overrideWithValue(settings),
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(library),
        playerServiceProvider.overrideWithValue(player),
        songRescueServiceProvider.overrideWithValue(FakeSongRescueService()),
        ...overrides,
      ],
    );
    addTearDown(container.dispose);
    container.listen(analysisJobRunnerProvider, (_, _) {});
  }

  Future<void> showPage(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: themedApp(const MusicMapPage())),
    );
    await _settle(tester);
  }

  Future<void> closeAll(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(seconds: 1));
  }

  for (final start in AnalysisStart.values) {
    testWidgets('"Turn on song analysis" starts it, chosen before: ${start.name}', (tester) async {
      await open(
        tester,
        settings: AppSettings(isOnboardingFinished: true, isAiEnabled: false, analysisStart: start),
      );
      job.setCharging(true);
      await showPage(tester);
      expect(job.isRunning, isFalse);

      await tester.tap(find.text(_l10n.mapAiOffButton));
      await _settle(tester);

      expect(job.isRunning, isTrue);
      expect(library.notificationRequestCount, 1);
      expect(find.text(_l10n.mapEmptyTitle), findsOneWidget);
      expect(
        container.read(appSettingsProvider).analysisStart,
        // As "Start song analysis" in Settings does: its charging switch is on at first.
        start == AnalysisStart.notNow ? AnalysisStart.onlyWhileCharging : start,
      );
      await closeAll(tester);
    });
  }

  testWidgets('"Turn on song analysis" with songs analysed before leads to the town', (
    tester,
  ) async {
    await open(
      tester,
      analysed: 4,
      settings: const AppSettings(isOnboardingFinished: true, isAiEnabled: false),
    );
    await showPage(tester);
    await tester.tap(find.text(_l10n.mapAiOffButton));
    await _settle(tester);
    expect(find.byType(MapStage), findsOneWidget);
    expect(find.textContaining(_l10n.mapSoFar(4, 6)), findsOneWidget);
    await closeAll(tester);
  });

  testWidgets('"Try again" after a real error reads the tags again too', (tester) async {
    var isBroken = true;
    await open(
      tester,
      analysed: 6,
      settings: const AppSettings(isOnboardingFinished: true),
      overrides: [
        libraryTagsProvider.overrideWith((ref) async {
          if (isBroken) throw StateError('the database is locked');
          final facts = await ref.watch(songFactsRepositoryProvider).libraryFacts();
          return LibraryTags(
            analysedSongCount: facts.factsBySongId.length,
            labels: facts.labels,
            filterTags: facts.factsBySongId,
            bpmBounds: null,
          );
        }),
      ],
    );
    await showPage(tester);
    expect(find.text(_l10n.libraryLoadError), findsOneWidget);

    await tester.tap(find.text(_l10n.libraryTryAgain));
    await _settle(tester);
    expect(find.text(_l10n.libraryLoadError), findsOneWidget, reason: 'still broken');

    isBroken = false;
    await tester.tap(find.text(_l10n.libraryTryAgain));
    await _settle(tester);
    expect(find.byType(MapStage), findsOneWidget);
    await closeAll(tester);
  });

  testWidgets('its route keeps the mini player and the bottom bar; Back leads out', (tester) async {
    await open(tester, analysed: 6, settings: const AppSettings(isOnboardingFinished: true));
    var miniPlayerTaps = 0;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(
          AppShell(
            miniPlayer: GestureDetector(
              key: _miniPlayerKey,
              behavior: HitTestBehavior.opaque,
              onTap: () => miniPlayerTaps++,
              child: const SizedBox(width: double.infinity, height: 64),
            ),
            tabRouteBuilder: (settings, {required tab, required rootScrollController}) =>
                MaterialPageRoute<void>(
                  settings: settings,
                  builder: (context) => Scaffold(
                    body: Center(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).push(musicMapRoute()),
                        child: const Text('open the map'),
                      ),
                    ),
                  ),
                ),
          ),
        ),
      ),
    );
    await _settle(tester);
    await tester.tap(find.text('open the map').hitTestable());
    await _settle(tester);
    expect(find.byType(MapStage), findsOneWidget);
    await tester.tap(find.byKey(_miniPlayerKey));
    expect(miniPlayerTaps, 1);
    for (final tab in ['Home', 'Library', 'Playlists']) {
      expect(find.text(tab).hitTestable(), findsWidgets);
    }
    expect(find.text(_l10n.mapTapHint).hitTestable(), findsOneWidget);

    // All six songs are in one neighbourhood, in the middle of the town.
    await tester.tapAt(tester.getCenter(find.byType(TownView)));
    await _settle(tester);
    expect(find.byType(RoundButton), findsNWidgets(6));
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.byType(RoundButton), findsNothing);
    expect(find.byType(MapStage), findsOneWidget, reason: 'Back only closed the neighbourhood');

    await tester.tap(find.byTooltip(_l10n.back).hitTestable());
    await _settle(tester);
    expect(find.byType(MusicMapPage), findsNothing);
    await closeAll(tester);
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 200));
  }
}
