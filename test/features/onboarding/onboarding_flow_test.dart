import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
  }) => ProviderScope(
    overrides: [
      libraryServiceProvider.overrideWithValue(library),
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

  for (final variant in themeVariants) {
    testWidgets('every step in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      library.grantsPermissionOnRequest = false;
      await tester.pumpWidget(
        app(brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.pumpAndSettle();
      await expectAccessibleTapTargets(tester);

      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      expect(find.text('Allow music access'), findsOneWidget);
      await expectAccessibleTapTargets(tester);

      await tester.tap(find.text('Allow access'));
      await tester.pumpAndSettle();
      expect(find.text('Music access is off'), findsOneWidget);
      await expectAccessibleTapTargets(tester);

      library.grantsPermissionOnRequest = true;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Pick music folders'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Song analysis'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('the denied state opens the app settings', (tester) async {
    usePhoneWindow(tester);
    library.grantsPermissionOnRequest = false;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allow access'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open app settings'));
    expect(appSettingsOpened, 1);
  });

  testWidgets('Done hands over the chosen analysis start', (tester) async {
    usePhoneWindow(tester);
    library.isPermissionGranted = true;
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Done'), 200);
    await tester.tap(find.text('Done'));
    expect(finished, [OnboardingAnalysisChoice.notNow]);
  });
}
