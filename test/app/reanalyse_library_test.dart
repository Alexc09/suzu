import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/analysis/analysis_wiring.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/features/settings/settings_page.dart';
import 'package:music_player/platform/fake_analysis_job_service.dart';
import 'package:music_player/platform/fake_library_chords_service.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/providers.dart';

import '../core/ui_test_kit.dart';
import '../data/test_kit.dart';

/// Android can't note the job: the storage is full.
class _FullPhoneService extends FakeAnalysisJobService {
  @override
  Future<void> startAgain(List<int> mediaStoreIds, {required bool onlyWhileCharging}) =>
      Future.error(PlatformException(code: 'SQLiteFullException'));
}

/// Settings › AI features › "Re-analyse library" from the row to the job: the real page, sheet,
/// controls and controller, with the fake Android job.
void main() {
  setUpAll(loadAppFonts);
  late AppDatabase db;
  late FakeAnalysisJobService job;
  late ProviderContainer container;

  /// The phone's songs 101 to 106: the first [tagged] have tags from the phone, the next
  /// [imported] have imported ones.
  Future<void> open(
    WidgetTester tester,
    AnalysisStart start, {
    required int tagged,
    int imported = 0,
    FakeAnalysisJobService? service,
  }) async {
    usePhoneWindow(tester, size: const Size(412, 4000));
    db = inMemoryDatabase();
    addTearDown(db.close);
    job = service ?? FakeAnalysisJobService();
    await tester.runAsync(() async {
      final ids = await seedSongs(db, [for (var id = 101; id <= 106; id++) scannedSong(id)]);
      for (final (index, id) in ids.take(tagged + imported).indexed) {
        await seedAnalysis(
          db,
          id,
          embedding: axisEmbedding(0, Random(1)),
          source: index < tagged ? AnalysisSource.phone : AnalysisSource.imported,
        );
      }
    });
    container = ProviderContainer(
      // Other rows of the page ask Android for things a test has not.
      retry: (_, _) => null,
      overrides: [
        ...analysisOverrides(),
        analysisJobServiceProvider.overrideWithValue(job),
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
        initialAppSettingsProvider.overrideWithValue(
          AppSettings(isOnboardingFinished: true, analysisStart: start),
        ),
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(FakeLibraryService()),
        libraryChordsServiceProvider.overrideWithValue(FakeLibraryChordsService()),
        songRescueServiceProvider.overrideWithValue(FakeSongRescueService()),
      ],
    );
    addTearDown(container.dispose);
    container.listen(analysisJobRunnerProvider, (_, _) {});
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: themedApp(const SettingsPage())),
    );
    await _settle(tester);
  }

  Future<void> reanalyse(WidgetTester tester) async {
    await _tap(tester, 'Re-analyse library');
    await _tap(tester, 'Re-analyse');
    expect(find.text('Re-analysis started. It runs in the background.'), findsOneWidget);
  }

  AnalysisStart choice() => container.read(appSettingsProvider).analysisStart;

  testWidgets('ends a pause, and Cancel brings it back', (tester) async {
    await open(tester, AnalysisStart.now, tagged: 4);
    await job.pause();
    await _settle(tester);
    expect(find.text('Song analysis is paused'), findsOneWidget);

    await reanalyse(tester);
    expect(job.isRunning, isTrue);
    expect(find.text('Song analysis is paused'), findsNothing);

    await _tap(tester, 'Cancel');
    expect(job.isPaused, isTrue);
    expect(job.pending, [105, 106]);
    expect(find.text('Song analysis is paused'), findsOneWidget);
  });

  testWidgets('waits only for the charger after a pause, when that is chosen', (tester) async {
    await open(tester, AnalysisStart.onlyWhileCharging, tagged: 4);
    await job.pause();
    await _settle(tester);
    await reanalyse(tester);
    expect(job.isRunning, isFalse);
    job.setCharging(true);
    expect(job.isRunning, isTrue);
  });

  testWidgets('takes failed songs and songs without tags too, and counts what it queues', (
    tester,
  ) async {
    await open(tester, AnalysisStart.now, tagged: 4, imported: 1);
    // No results are set, so every song fails.
    while (job.finishNext() != null) {}
    await _settle(tester);
    expect(job.failed, {106});

    for (var round = 0; round < 2; round++) {
      await _tap(tester, 'Re-analyse library');
      expect(find.textContaining('all 5 songs'), findsOneWidget);
      await _tap(tester, 'Re-analyse');
      expect(job.pending, [106, 101, 102, 103, 104]);
      while (job.finishNext() != null) {}
      await _settle(tester);
      expect(job.failed, {101, 102, 103, 104, 106});
    }
  });

  testWidgets('Cancel does not try a song that failed before once more', (tester) async {
    await open(tester, AnalysisStart.now, tagged: 5);
    while (job.finishNext() != null) {}
    await _settle(tester);
    await reanalyse(tester);
    expect(job.pending, hasLength(6));
    await _tap(tester, 'Cancel');
    expect(job.pending, isEmpty);
    expect(job.failed, {106});
  });

  testWidgets('Cancel brings back Not now, also when done again', (tester) async {
    await open(tester, AnalysisStart.notNow, tagged: 4);
    for (var round = 0; round < 2; round++) {
      await reanalyse(tester);
      expect(choice(), AnalysisStart.onlyWhileCharging);
      expect(job.pending, hasLength(6));
      await _tap(tester, 'Cancel');
      expect(choice(), AnalysisStart.notNow);
      expect(job.pending, isEmpty);
    }
  });

  testWidgets('on a full phone it says that nothing was changed, and Not now stays', (
    tester,
  ) async {
    await open(tester, AnalysisStart.notNow, tagged: 4, service: _FullPhoneService());

    await _tap(tester, 'Re-analyse library');
    await _tap(tester, 'Re-analyse');

    expect(find.text('Couldn’t save. Nothing was changed.'), findsOneWidget);
    expect(choice(), AnalysisStart.notNow);
  });

  testWidgets('without a song to analyse the row does nothing, until there is one', (tester) async {
    await open(tester, AnalysisStart.now, tagged: 0, imported: 6);
    OptionRow row() => tester.widget(find.widgetWithText(OptionRow, 'Re-analyse library'));
    expect(row().onTap, isNull);
    await tester.runAsync(() => seedSongs(db, [scannedSong(107)]));
    await _settle(tester);
    expect(row().onTap, isNotNull);
    await _tap(tester, 'Re-analyse library');
    expect(find.textContaining('your 1 song again'), findsOneWidget);

    // It goes while the sheet is open.
    await tester.runAsync(
      () => (db.update(db.songs)..where((song) => song.mediaStoreId.equals(107))).write(
        const SongsCompanion(isMissing: Value(true)),
      ),
    );
    await _settle(tester);
    expect(find.textContaining('The app listens to'), findsNothing);
    await _tap(tester, 'Re-analyse');
    expect(find.text('Re-analyse your library?'), findsOneWidget);
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await _settle(tester);
}
