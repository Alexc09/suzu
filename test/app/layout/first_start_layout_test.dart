import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/feature_tour/feature_tour_page.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/features/onboarding/onboarding_state.dart';
import 'package:music_player/features/onboarding/onboarding_view_model.dart';
import 'package:music_player/features/onboarding/progress_dot.dart';

import '../../core/ui_test_kit.dart';
import '../../features/library_scan/scan_test_kit.dart';
import '../app_test_kit.dart';
import 'layout_test_kit.dart';

/// Every step of the first start, and the feature tour after it, holds its words in every
/// language, at normal and at large text.
void main() {
  // The names under the small covers of "Similar songs", the last page: a song's name may end in
  // "…". Every other text there wraps.
  final sampleSongCut = RegExp(r'^Tour 6 \w+ \d+% cut: .*tour_picture(s|_parts)\.dart');

  setUpAll(loadAppFonts);

  Future<TestApp> pumpFirstStart(WidgetTester tester) async {
    // What an earlier test loaded answers only in that test's own time.
    rootBundle.clear();
    final app = TestApp(
      isOnboardingFinished: false,
      moreSongs: [
        songRecord(3, folder: 'Music/Made-up Band/'),
        songRecord(4, folder: 'Music/Audiobooks/'),
        songRecord(5, folder: 'Music/Audiobooks/'),
      ],
    );
    app.library
      ..isPermissionGranted = false
      ..grantsPermissionOnRequest = false;
    await app.start(tester, size: narrowPhone);
    await settleLayout(tester);
    return app;
  }

  testWidgets('Setup: welcome and music access', (tester) async {
    await pumpFirstStart(tester);
    final setup = containerOf(tester).read(onboardingProvider.notifier);
    MusicAccessState access() => containerOf(tester).read(onboardingProvider).musicAccess;
    final faults = await layoutFaultsOf(tester, 'Setup welcome');

    await setup.start();
    await settleLayout(tester);
    faults.addAll(await layoutFaultsOf(tester, 'Setup access'));

    await setup.askPermission();
    await settleLayout(tester);
    expect(access(), MusicAccessState.denied);
    faults.addAll(await layoutFaultsOf(tester, 'Setup access denied'));

    await setup.askPermission();
    await settleLayout(tester);
    expect(access(), MusicAccessState.blocked);
    faults.addAll(await layoutFaultsOf(tester, 'Setup access blocked'));
    expectNoLayoutFaults(faults);
  });

  testWidgets('Setup: folders and song analysis', (tester) async {
    final app = await pumpFirstStart(tester);
    app.library.isPermissionGranted = true;
    final setup = containerOf(tester).read(onboardingProvider.notifier);
    await setup.start();
    await settleLayout(tester);
    expect(find.text('Audiobooks', skipOffstage: false), findsOneWidget);
    final faults = await layoutFaultsOf(tester, 'Setup folders');

    setup.foldersSaved();
    await settleLayout(tester);
    faults.addAll(await layoutFaultsOf(tester, 'Setup analysis'));

    setup.chooseAnalysis(OnboardingAnalysisChoice.notNow);
    await settleLayout(tester);
    faults.addAll(await layoutFaultsOf(tester, 'Setup analysis not now'));
    expectNoLayoutFaults(faults);
  });

  testWidgets('Feature tour', (tester) async {
    await pumpEmptyLayoutApp(tester);
    await openLayout(tester, (context) {
      unawaited(Navigator.of(context, rootNavigator: true).push(FeatureTourPage.route(context)));
    });
    final faults = <String>{};
    final pageCount = find.byType(ProgressDot).evaluate().length;
    expect(pageCount, greaterThan(1));
    for (var page = 0; page < pageCount; page++) {
      await tapLayout(tester, find.byType(ProgressDot).at(page));
      faults.addAll(await layoutFaultsOf(tester, 'Tour ${page + 1}'));
    }
    expectNoLayoutFaults(faults..removeWhere(sampleSongCut.hasMatch));
  });

  testWidgets('Feature tour with the last message of the setup', (tester) async {
    await pumpEmptyLayoutApp(tester);
    await openLayout(tester, (context) {
      unawaited(Navigator.of(context, rootNavigator: true).push(FeatureTourPage.route(context)));
    });
    await expectLayoutHolds(
      tester,
      'Tour after Not now',
      before: () async {
        final context = tester.element(find.byType(FeatureTourPage));
        ScaffoldMessenger.of(context).clearSnackBars();
        await tester.pump(const Duration(seconds: 1));
        final message = AppLocalizations.of(context).onboardingDoneNotNow;
        showAppSnackBar(context, message: message);
        await settleLayout(tester);
        expect(find.text(message), findsOneWidget);
      },
    );
  });
}
