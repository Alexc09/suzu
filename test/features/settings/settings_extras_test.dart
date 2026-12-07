import 'dart:async';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/about_page.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/features/settings/credits.dart';
import 'package:music_player/features/settings/look_section.dart';
import 'package:music_player/features/settings/open_source_sheet.dart';
import 'package:music_player/features/settings/reanalyse_sheet.dart';
import 'package:music_player/features/settings/settings_ports.dart';
import 'package:music_player/features/settings/whats_new/whats_new.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../analysis_fakes.dart';

/// Settings parts from the 2026-12-06 design audit: Re-analyse library, the open-source sheet,
/// About's What's new and AutoEq credit, and Colour source.
void main() {
  setUpAll(loadAppFonts);

  group('Re-analyse library', () {
    Widget host(FakeAnalysis analysis, {required int fixCount}) => ProviderScope(
      overrides: [
        ...analysis.overrides,
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
        initialAppSettingsProvider.overrideWithValue(
          const AppSettings(analysisStart: AnalysisStart.now),
        ),
        databaseProvider.overrideWith((ref) {
          final db = inMemoryDatabase();
          ref.onDispose(db.close);
          return db;
        }),
        libraryServiceProvider.overrideWithValue(FakeLibraryService()),
        reanalyseCountsProvider.overrideWith((ref) async => (songCount: 646, fixCount: fixCount)),
      ],
      child: themedApp(
        Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => confirmReanalyse(context, ref),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    testWidgets('asks first, starts, and Cancel in the message stops it', (tester) async {
      usePhoneWindow(tester);
      final analysis = FakeAnalysis();
      await tester.pumpWidget(host(analysis, fixCount: 3));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Re-analyse your library?'), findsOneWidget);
      expect(find.textContaining('The app listens to all 646 songs again'), findsOneWidget);
      expect(find.text('You can keep listening.'), findsOneWidget);
      expect(
        find.text(
          '3 songs with tags you changed keep your answer. A new analysis never overwrites a fix.',
        ),
        findsOneWidget,
      );
      await expectAccessibleTapTargets(tester);

      await tester.tap(find.text('Re-analyse'));
      await tester.pumpAndSettle();
      expect(analysis.calls, ['reanalyseAll']);
      expect(find.text('Re-analysis started. It runs in the background.'), findsOneWidget);

      await tester.tap(find.widgetWithText(SnackBarAction, 'Cancel'));
      await tester.pumpAndSettle();
      expect(analysis.calls, ['reanalyseAll', 'stopReanalysis']);
      expect(
        find.text('Re-analysis stopped. Songs it did not reach yet keep their tags.'),
        findsOneWidget,
      );
    });

    testWidgets('Cancel in the message stops it after the page has closed, and says so', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final analysis = FakeAnalysis();
      await tester.pumpWidget(host(analysis, fixCount: 3));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Re-analyse'));
      await tester.pumpAndSettle();
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator).first)
            .pushReplacement(MaterialPageRoute<void>(builder: (_) => const Scaffold())),
      );
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsNothing);
      await tester.tap(find.widgetWithText(SnackBarAction, 'Cancel'));
      await tester.pumpAndSettle();
      expect(analysis.calls, ['reanalyseAll', 'stopReanalysis']);
      expect(
        find.text('Re-analysis stopped. Songs it did not reach yet keep their tags.'),
        findsOneWidget,
      );
    });

    testWidgets('Cancel in the sheet starts nothing', (tester) async {
      usePhoneWindow(tester);
      final analysis = FakeAnalysis();
      await tester.pumpWidget(host(analysis, fixCount: 0));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Tags you change are never overwritten.'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(analysis.calls, isEmpty);
    });
  });

  group('Open source sheet', () {
    Widget host({VoidCallback? openCode}) => ProviderScope(
      overrides: [if (openCode != null) openSourceCodeProvider.overrideWithValue(openCode)],
      child: themedApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showOpenSourceSheet(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    testWidgets('has no "Open the code" while there is no public link', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(host());
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Free and open source'), findsOneWidget);
      expect(find.text('Anyone can read the code'), findsOneWidget);
      expect(find.text('Open the code'), findsNothing);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Free and open source'), findsNothing);
    });

    testWidgets('"Open the code" opens the link once there is one', (tester) async {
      usePhoneWindow(tester);
      var opened = 0;
      await tester.pumpWidget(host(openCode: () => opened++));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open the code'));
      await tester.pumpAndSettle();
      expect(opened, 1);
    });
  });

  for (final variant in themeVariants) {
    testWidgets('About shows What’s new, the promise, AutoEq and the GPL row in ${variant.name}', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appVersionProvider.overrideWithValue('1.0.0 (1)'),
            libraryCreditsProvider.overrideWith(
              (ref) => Credits.parse(File(Credits.assetPath).readAsStringSync()).libraries,
            ),
            whatsNewProvider.overrideWith(
              (ref) => const [
                WhatsNewRelease(
                  version: '1.0',
                  changes: [
                    {'en': 'Made-up change one'},
                    {'en': 'Made-up change two'},
                    {'en': 'Made-up change three'},
                    {'en': 'Made-up change four'},
                    {'en': 'Made-up change five'},
                  ],
                ),
              ],
            ),
          ],
          child: themedApp(
            const AboutPage(),
            brightness: variant.brightness,
            textScale: variant.textScale,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('What’s new in 1.0'), findsOneWidget);
      expect(find.text('Made-up change four'), findsOneWidget);
      expect(find.text('Made-up change five'), findsNothing, reason: 'only the first 4 show');
      expect(find.text('Our promise: no update removes a feature'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      await tester.scrollUntilVisible(find.text('AutoEq'), 300);
      expect(find.textContaining('oratory1990 and crinacle'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Open source (GPL-3.0)'), 300);
      // Built is not yet on screen: how far the row is depends on the number of libraries.
      await tester.ensureVisible(find.text('Open source (GPL-3.0)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open source (GPL-3.0)'));
      await tester.pumpAndSettle();
      expect(find.text('Free and open source'), findsOneWidget);
    });
  }

  testWidgets('Look has Theme, Colour theme and App language only', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore())],
        child: themedApp(const Scaffold(body: SingleChildScrollView(child: LookSection()))),
      ),
    );
    await tester.pumpAndSettle();
    for (final row in ['Theme', 'Colour theme', 'App language']) {
      expect(find.text(row), findsOneWidget);
    }
    expect(find.text('Colours follow the cover of the song playing.'), findsOneWidget);
    expect(find.text('Colour source'), findsNothing);
    expect(find.text('Now playing style'), findsNothing);
  });
}
