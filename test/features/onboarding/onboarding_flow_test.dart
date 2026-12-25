import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/features/onboarding/onboarding_flow.dart';
import 'package:music_player/features/onboarding/onboarding_state.dart';
import 'package:music_player/features/onboarding/onboarding_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';

import '../../core/double_tap.dart';
import '../../core/ui_test_kit.dart';

void main() {
  late FakeLibraryService library;
  late List<OnboardingAnalysisChoice> finished;
  late int appSettingsOpened;
  int? foundSongCount;

  /// Holds the folder step's save open; null: it takes no time.
  Completer<void>? savingFolders;

  setUpAll(loadAppFonts);
  setUp(() {
    library = FakeLibraryService();
    finished = [];
    appSettingsOpened = 0;
    foundSongCount = 646;
    savingFolders = null;
  });

  /// The folder step is library_scan's; a stand-in with its Continue button is enough here.
  Widget folderStep(
    BuildContext context, {
    required Widget header,
    required String continueLabel,
    required VoidCallback onSaved,
  }) => Column(
    children: [
      header,
      FilledButton(
        onPressed: () async {
          await savingFolders?.future;
          onSaved();
        },
        child: Text(continueLabel),
      ),
    ],
  );

  Widget app({
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool isAiEnabled = true,
  }) => ProviderScope(
    overrides: [
      libraryServiceProvider.overrideWithValue(library),
      aiEnabledProvider.overrideWithValue(isAiEnabled),
      onboardingAppSettingsOpenerProvider.overrideWithValue(() async => appSettingsOpened++),
      onboardingSongCountProvider.overrideWithValue(() => foundSongCount),
    ],
    child: themedApp(
      OnboardingFlow(folderStep: folderStep, onFinished: (choice) async => finished.add(choice)),
      brightness: brightness,
      textScale: textScale,
    ),
  );

  Future<void> tapAndSettle(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  /// The progress dots' screen-reader label.
  Finder stepLabel(String label) => find.bySemanticsLabel(label);

  for (final variant in themeVariants) {
    testWidgets('every step and state in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      final semantics = tester.ensureSemantics();
      library.grantsPermissionOnRequest = false;
      await tester.pumpWidget(app(brightness: variant.brightness, textScale: variant.textScale));
      await tester.pumpAndSettle();

      // Welcome.
      expect(find.text('Your music, on your phone'), findsOneWidget);
      expect(
        find.text(
          'A free player for the songs you own. It works offline and understands your music.',
        ),
        findsOneWidget,
      );
      expect(find.text('Suzu'), findsOneWidget);
      expect(stepLabel('Step 1 of 4'), findsOneWidget);
      expect(find.byTooltip('Back'), findsNothing);
      await expectAccessibleTapTargets(tester);

      // Music access.
      await tapAndSettle(tester, 'Get started');
      expect(find.text('Allow music access'), findsOneWidget);
      expect(find.text('Only music and audio files'), findsOneWidget);
      expect(find.text('Your files stay as they are'), findsOneWidget);
      expect(find.text('Nothing is sent anywhere'), findsOneWidget);
      expect(stepLabel('Step 2 of 4'), findsOneWidget);
      await expectAccessibleTapTargets(tester);

      // Denied: Android will ask once more.
      await tapAndSettle(tester, 'Allow access');
      expect(find.text('Music access is off'), findsOneWidget);
      expect(find.textContaining('Android asks twice at most.'), findsOneWidget);
      expect(find.text('Open app settings'), findsNothing);
      await expectAccessibleTapTargets(tester);

      // Blocked: only the app's settings can turn it on.
      await tapAndSettle(tester, 'Try again');
      expect(find.text('Turn on music access in settings'), findsOneWidget);
      expect(
        find.text('Tap Permissions, then Music and audio.', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsNothing);
      await expectAccessibleTapTargets(tester);

      // Turned on in Android's settings, then back in the app.
      library.isPermissionGranted = true;
      final container = ProviderScope.containerOf(tester.element(find.byType(OnboardingFlow)));
      await container.read(onboardingProvider.notifier).recheckPermission();
      await tester.pumpAndSettle();
      expect(find.text('Pick music folders'), findsOneWidget);
      expect(stepLabel('Step 3 of 4'), findsOneWidget);

      // Song analysis.
      await tapAndSettle(tester, 'Continue');
      expect(find.text('Song analysis'), findsOneWidget);
      expect(stepLabel('Step 4 of 4'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      semantics.dispose();
    });
  }

  testWidgets('blocked: Open app settings opens them and the steps show', (tester) async {
    usePhoneWindow(tester);
    library.grantsPermissionOnRequest = false;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tapAndSettle(tester, 'Get started');
    await tapAndSettle(tester, 'Allow access');
    await tapAndSettle(tester, 'Try again');

    expect(find.text('Tap Open app settings.', findRichText: true), findsOneWidget);
    expect(
      find.text('Choose Allow, then come back. The app moves on by itself.', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(find.text('Open app settings'));
    expect(appSettingsOpened, 1);
    expect(library.permissionRequestCount, 2);
  });

  testWidgets('denied: Try again and Allow moves on to the folders', (tester) async {
    usePhoneWindow(tester);
    library.grantsPermissionOnRequest = false;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tapAndSettle(tester, 'Get started');
    await tapAndSettle(tester, 'Allow access');

    library.grantsPermissionOnRequest = true;
    await tapAndSettle(tester, 'Try again');
    expect(find.text('Pick music folders'), findsOneWidget);
  });

  testWidgets('back from the folders goes to Welcome', (tester) async {
    usePhoneWindow(tester);
    library.isPermissionGranted = true;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tapAndSettle(tester, 'Get started');
    expect(find.text('Pick music folders'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Your music, on your phone'), findsOneWidget);
  });

  Future<void> openAnalysisStep(WidgetTester tester) async {
    usePhoneWindow(tester);
    library.isPermissionGranted = true;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tapAndSettle(tester, 'Get started');
    await tapAndSettle(tester, 'Continue');
  }

  Future<void> pickAndFinish(WidgetTester tester, String choice) async {
    await tester.scrollUntilVisible(find.text(choice), 200);
    await tapAndSettle(tester, choice);
    await tester.scrollUntilVisible(find.text('Done'), 200);
    await tester.tap(find.text('Done'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1)); // The snackbar rises.
  }

  testWidgets('the second tap of a double tap on Continue does not press Done', (tester) async {
    usePhoneWindow(tester);
    library.isPermissionGranted = true;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tapAndSettle(tester, 'Get started');
    // The folder step's real button is where Done comes; this stand-in's is not.
    await tapAtTime(tester, tester.getCenter(find.text('Continue')), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Done'), 200);
    final done = tester.getCenter(find.text('Done'));
    await tapAtTime(tester, done, const Duration(milliseconds: 1160));
    await tester.pumpAndSettle();
    expect(finished, isEmpty);
    await tapAtTime(tester, done, const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();
    expect(finished, hasLength(1));
  });

  testWidgets('song analysis: the facts and three choices, "Only while charging" by default', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openAnalysisStep(tester);
    expect(find.text('On this phone'), findsOneWidget);
    expect(find.text('Keep using the app.'), findsOneWidget);
    expect(find.textContaining('not in this version'), findsNothing);
    await tester.scrollUntilVisible(find.text('Not now'), 200);
    expect(find.text('When should it run?'), findsOneWidget);
    expect(find.text('Runs in the background. Fastest while charging.'), findsOneWidget);
    expect(find.text('You can start it later in Settings › AI features.'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Only while charging')),
      matchesSemantics(
        label: 'Only while charging\nSaves battery, but takes longer.',
        isInMutuallyExclusiveGroup: true,
        hasCheckedState: true,
        isChecked: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    await expectAccessibleTapTargets(tester);
    semantics.dispose();
  });

  for (final (choice, expected, snackbar) in [
    (
      'Start now',
      OnboardingAnalysisChoice.startNow,
      'All set. Analysing 646 songs in the background.',
    ),
    (
      'Only while charging',
      OnboardingAnalysisChoice.onlyWhileCharging,
      'All set. Analysis starts when the phone charges.',
    ),
    (
      'Not now',
      OnboardingAnalysisChoice.notNow,
      'All set. Start song analysis any time in Settings.',
    ),
  ]) {
    testWidgets('"$choice" finishes with its snackbar', (tester) async {
      await openAnalysisStep(tester);
      await pickAndFinish(tester, choice);
      expect(finished, [expected]);
      expect(find.text(snackbar), findsOneWidget);
    });

    testWidgets('notifications are asked only after music access, and only for "$choice" when '
        'analysis is on (R2-E05)', (tester) async {
      await openAnalysisStep(tester);
      expect(library.notificationRequestCount, 0, reason: 'music access asks for music only');
      await tester.scrollUntilVisible(find.text(choice), 200);
      await tester.tap(find.text(choice));
      await tester.pumpAndSettle();
      const note =
          'After Done, Android asks if the app may send you notifications: analysis shows its '
          'progress there.';
      final isOn = expected != OnboardingAnalysisChoice.notNow;
      expect(find.text(note), isOn ? findsOneWidget : findsNothing);
      await pickAndFinish(tester, choice);
      expect(library.notificationRequestCount, isOn ? 1 : 0);
    });
  }

  for (final (songCount, snackbar) in [
    (null, 'All set. Analysing your songs in the background.'),
    (0, 'All set. Analysing your songs in the background.'),
    (1, 'All set. Analysing 1 song in the background.'),
  ]) {
    testWidgets('"Start now" with $songCount songs found', (tester) async {
      foundSongCount = songCount;
      await openAnalysisStep(tester);
      await pickAndFinish(tester, 'Start now');
      expect(find.text(snackbar), findsOneWidget);
    });
  }

  testWidgets('the snackbar stays when the main screen replaces onboarding', (tester) async {
    usePhoneWindow(tester);
    library.isPermissionGranted = true;
    final isFinished = ValueNotifier(false);
    addTearDown(isFinished.dispose);
    // Like lib/app's gate: the app's own home swaps onboarding for the main screen.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryServiceProvider.overrideWithValue(library),
          onboardingSongCountProvider.overrideWithValue(() => foundSongCount),
        ],
        child: MaterialApp(
          theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ValueListenableBuilder(
            valueListenable: isFinished,
            builder: (context, finished, _) => finished
                ? const Scaffold(body: Text('Main screen'))
                : OnboardingFlow(
                    folderStep: folderStep,
                    onFinished: (_) async => isFinished.value = true,
                  ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapAndSettle(tester, 'Get started');
    await tapAndSettle(tester, 'Continue');
    await pickAndFinish(tester, 'Start now');
    await tester.pumpAndSettle();
    expect(find.text('Main screen'), findsOneWidget);
    expect(find.text('All set. Analysing 646 songs in the background.'), findsOneWidget);
  });

  for (final variant in themeVariants) {
    testWidgets('song analysis choices in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      library.isPermissionGranted = true;
      await tester.pumpWidget(app(brightness: variant.brightness, textScale: variant.textScale));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, 'Get started');
      await tapAndSettle(tester, 'Continue');
      await tester.scrollUntilVisible(find.text('Not now'), 200);
      await tapAndSettle(tester, 'Not now');
      await expectAccessibleTapTargets(tester);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('with the AI features off, the folders step reads Done and ends', (tester) async {
    usePhoneWindow(tester);
    final semantics = tester.ensureSemantics();
    library.isPermissionGranted = true;
    await tester.pumpWidget(app(isAiEnabled: false));
    await tester.pumpAndSettle();
    expect(stepLabel('Step 1 of 3'), findsOneWidget);
    await tapAndSettle(tester, 'Get started');
    expect(stepLabel('Step 3 of 3'), findsOneWidget);

    await tapAndSettle(tester, 'Done');
    expect(finished, [OnboardingAnalysisChoice.notNow]);
    expect(find.text('Song analysis'), findsNothing);
    semantics.dispose();
  });

  for (final isAiEnabled in [true, false]) {
    testWidgets('Back while the folders are saved stays on Welcome (AI $isAiEnabled)', (
      tester,
    ) async {
      usePhoneWindow(tester);
      library.isPermissionGranted = true;
      savingFolders = Completer();
      await tester.pumpWidget(app(isAiEnabled: isAiEnabled));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, 'Get started');
      await tester.tap(find.byType(FilledButton).last);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      savingFolders!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Get started'), findsOneWidget);
      expect(finished, isEmpty);
    });
  }
}
