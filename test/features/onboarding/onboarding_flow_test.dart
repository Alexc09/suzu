import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/features/onboarding/onboarding_flow.dart';
import 'package:music_player/features/onboarding/onboarding_state.dart';
import 'package:music_player/features/onboarding/onboarding_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

void main() {
  late FakeLibraryService library;
  late List<OnboardingAnalysisChoice> finished;
  late int appSettingsOpened;

  setUpAll(loadAppFonts);
  setUp(() {
    library = FakeLibraryService();
    finished = [];
    appSettingsOpened = 0;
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
      FilledButton(onPressed: onSaved, child: Text(continueLabel)),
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
      onboardingAppSettingsOpenerProvider.overrideWithValue(
        () async => appSettingsOpened++,
      ),
    ],
    child: themedApp(
      OnboardingFlow(
        folderStep: folderStep,
        onFinished: (choice) async => finished.add(choice),
      ),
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
      await tester.pumpWidget(
        app(brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.pumpAndSettle();

      // Welcome.
      expect(find.text('Your music, on your phone'), findsOneWidget);
      expect(
        find.text(
          'A free player for the songs you own. It works offline and understands your music.',
        ),
        findsOneWidget,
      );
      expect(find.text('Name TBD'), findsOneWidget);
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
      expect(
        find.textContaining('Android asks twice at most.'),
        findsOneWidget,
      );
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
      final container = ProviderScope.containerOf(
        tester.element(find.byType(OnboardingFlow)),
      );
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

  testWidgets('blocked: Open app settings opens them and the steps show', (
    tester,
  ) async {
    usePhoneWindow(tester);
    library.grantsPermissionOnRequest = false;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tapAndSettle(tester, 'Get started');
    await tapAndSettle(tester, 'Allow access');
    await tapAndSettle(tester, 'Try again');

    expect(
      find.text('Tap Open app settings.', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.text(
        'Choose Allow, then come back. The app moves on by itself.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Open app settings'));
    expect(appSettingsOpened, 1);
    expect(library.permissionRequestCount, 2);
  });

  testWidgets('denied: Try again and Allow moves on to the folders', (
    tester,
  ) async {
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

  testWidgets(
    'song analysis keeps the milestone-1 note and offers no way to start it',
    (tester) async {
      usePhoneWindow(tester);
      library.isPermissionGranted = true;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tapAndSettle(tester, 'Get started');
      await tapAndSettle(tester, 'Continue');

      expect(
        find.textContaining(
          'Listening on the phone is not in this version yet.',
        ),
        findsOneWidget,
      );
      expect(find.text('On this phone'), findsOneWidget);
      expect(find.text('Start now'), findsNothing);
      expect(
        find.byType(RadioListTile<OnboardingAnalysisChoice>),
        findsNothing,
      );

      await tapAndSettle(tester, 'Done');
      expect(finished, [OnboardingAnalysisChoice.onlyWhileCharging]);
    },
  );

  testWidgets(
    'with the AI features off, the folders step reads Done and ends',
    (tester) async {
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
    },
  );
}
