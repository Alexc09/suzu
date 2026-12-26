import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/features/settings/settings_page.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../analysis_fakes.dart';

/// Settings › AI features: the master switch's analysis subtitle and the song analysis rows
/// (design item 10).
void main() {
  late InMemorySettingsStore store;
  late FakeAnalysis analysis;
  late FakeLibraryService library;

  setUpAll(loadAppFonts);
  setUp(() {
    store = InMemorySettingsStore();
    analysis = FakeAnalysis();
    library = FakeLibraryService();
  });

  Future<void> show(
    WidgetTester tester, {
    AnalysisStart analysisStart = AnalysisStart.onlyWhileCharging,
    bool isAiEnabled = true,
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...analysis.overrides,
          libraryServiceProvider.overrideWithValue(library),
          sharedSettingsStoreProvider.overrideWithValue(store),
          initialAppSettingsProvider.overrideWithValue(
            AppSettings(
              analysisStart: analysisStart,
              isAiEnabled: isAiEnabled,
              isOnboardingFinished: true,
            ),
          ),
        ],
        child: themedApp(const SettingsPage(), brightness: brightness, textScale: textScale),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The text under the AI switch while songs are left: [status], then where the analysis happens.
  Finder switchText(String status) =>
      find.text('$status\nAnalysis happens on your phone. Nothing is sent out.');

  AnalysisStart savedStart() => AppSettings.fromJson(store.saved).analysisStart;

  bool chargingSwitch(WidgetTester tester) => tester
      .widget<GlassSwitch>(
        find.descendant(
          of: find.ancestor(
            of: find.text('Analyse only while charging'),
            matching: find.byType(MergeSemantics),
          ),
          matching: find.byType(GlassSwitch),
        ),
      )
      .value;

  for (final variant in themeVariants) {
    testWidgets('while analysing: subtitle, charging switch, Pause (${variant.name})', (
      tester,
    ) async {
      analysis.progress = runningProgress(25, 40, minutesLeft: 75);
      await show(tester, brightness: variant.brightness, textScale: variant.textScale);
      expect(switchText('25 of 40 songs analysed\nAbout 1\u00A0h 15\u00A0min left'), findsOneWidget);
      expect(chargingSwitch(tester), isTrue);
      expect(find.text('Start song analysis'), findsNothing);
      expect(find.text('Pause song analysis'), findsOneWidget);
      await expectAccessibleTapTargets(tester);

      // At 200% text the AI group sits below the screen (the Playback group above it has two rows).
      // Scrolled to the middle, clear of the top bar.
      await Scrollable.ensureVisible(tester.element(find.text('Pause')), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pause'));
      expect(analysis.calls, ['pause']);
    });

    testWidgets('the first songs: "Working out the time left" (${variant.name})', (tester) async {
      analysis.progress = runningProgress(2, 40);
      await show(tester, brightness: variant.brightness, textScale: variant.textScale);
      expect(switchText('2 of 40 songs analysed\nWorking out the time left'), findsOneWidget);
    });

    testWidgets('"Not now": the Start row (${variant.name})', (tester) async {
      analysis.progress = notRunningProgress(10, 40);
      await show(
        tester,
        analysisStart: AnalysisStart.notNow,
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      expect(switchText('10 of 40 songs analysed · not running'), findsOneWidget);
      expect(find.text('Start song analysis'), findsOneWidget);
      expect(
        find.text('30 songs not analysed yet. You picked “Not now” at setup.'),
        findsOneWidget,
      );
      expect(find.text('Pause song analysis'), findsNothing);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('"Not now" + Start follows the charging switch, with Undo', (tester) async {
    analysis.progress = notRunningProgress(10, 40);
    await show(tester, analysisStart: AnalysisStart.notNow);
    // The setup's default is "Only while charging", so the switch starts on.
    expect(chargingSwitch(tester), isTrue);

    await tester.tap(find.text('Start'));
    await pumpMessage(tester);
    expect(savedStart(), AnalysisStart.onlyWhileCharging);
    expect(find.text('Song analysis starts when the phone charges'), findsOneWidget);
    // Like setup, turning analysis on asks for notifications (its progress shows there).
    expect(library.notificationRequestCount, 1);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(savedStart(), AnalysisStart.notNow);

    // Under "Not now" the switch only picks what Start uses.
    await tester.tap(find.text('Analyse only while charging'));
    await tester.pumpAndSettle();
    expect(chargingSwitch(tester), isFalse);
    expect(savedStart(), AnalysisStart.notNow);
    expect(library.notificationRequestCount, 1);

    await tester.tap(find.text('Start'));
    await pumpMessage(tester);
    expect(savedStart(), AnalysisStart.now);
    expect(find.text('Song analysis started'), findsOneWidget);
    expect(find.text('Start song analysis'), findsNothing);
  });

  testWidgets('the charging switch sets when analysis runs', (tester) async {
    analysis.progress = waitingProgress(25, 40);
    await show(tester);
    expect(switchText('Paused · waiting for charging'), findsOneWidget);
    await tester.tap(find.text('Analyse only while charging'));
    await tester.pumpAndSettle();
    expect(savedStart(), AnalysisStart.now);
    expect(chargingSwitch(tester), isFalse);
    await tester.tap(find.text('Analyse only while charging'));
    await tester.pumpAndSettle();
    expect(savedStart(), AnalysisStart.onlyWhileCharging);
  });

  testWidgets('paused by the user: "Song analysis is paused" and Resume', (tester) async {
    analysis.progress = notRunningProgress(25, 40, isPausedByUser: true);
    await show(tester);
    expect(find.text('Song analysis is paused'), findsOneWidget);
    expect(find.text('15 songs not analysed yet.'), findsOneWidget);
    expect(find.text('Pause song analysis'), findsNothing);
    await tester.tap(find.text('Resume'));
    expect(analysis.calls, ['resume']);
  });

  testWidgets('every song analysed: no Start or Pause row', (tester) async {
    analysis.progress = doneProgress(40);
    await show(tester, analysisStart: AnalysisStart.notNow);
    expect(find.text('All 40 songs analysed'), findsOneWidget);
    expect(find.text('Start song analysis'), findsNothing);
    expect(find.text('Pause song analysis'), findsNothing);
  });

  testWidgets('AI switch off hides the analysis rows', (tester) async {
    analysis.progress = runningProgress(25, 40);
    const off = 'Off. Tags, suggestions and sound mixes are hidden.';
    analysis.progress = const AnalysisProgress(
      activity: AnalysisActivity.done,
      analysedCount: 25,
      songCount: 40,
    );
    await show(tester, isAiEnabled: false);
    expect(switchText(off), findsOneWidget);
    analysis.progress = doneProgress(40);
    await tester.pumpAndSettle();
    expect(find.text(off), findsOneWidget);
    expect(find.text('Analyse only while charging'), findsNothing);
    expect(find.text('Pause song analysis'), findsNothing);
  });
}
