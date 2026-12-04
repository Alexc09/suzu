import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/onboarding/onboarding_state.dart';
import 'package:music_player/features/onboarding/onboarding_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

void main() {
  late FakeLibraryService library;
  late ProviderContainer container;

  setUp(() {
    library = FakeLibraryService();
    container = ProviderContainer(
      overrides: [libraryServiceProvider.overrideWithValue(library)],
    );
    container.listen(onboardingProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  OnboardingState state() => container.read(onboardingProvider);
  OnboardingViewModel onboarding() =>
      container.read(onboardingProvider.notifier);

  test(
    'Get started skips the permission step when access is already on',
    () async {
      library.isPermissionGranted = true;
      await onboarding().start();
      expect(state().step, OnboardingStep.folders);
    },
  );

  test('allowing access moves on to the folders', () async {
    await onboarding().start();
    expect(state().step, OnboardingStep.permission);

    await onboarding().askPermission();

    expect(state().step, OnboardingStep.folders);
    expect(library.permissionRequestCount, 1);
  });

  test(
    'saying no shows the denied state; turning it on in app settings moves on',
    () async {
      library.grantsPermissionOnRequest = false;
      await onboarding().start();
      await onboarding().askPermission();
      expect(state().isPermissionDenied, isTrue);
      expect(state().step, OnboardingStep.permission);

      library.isPermissionGranted =
          true; // the user turned it on in Android's app settings
      await onboarding().recheckPermission();

      expect(state().step, OnboardingStep.folders);
      expect(state().isPermissionDenied, isFalse);
    },
  );

  test(
    'folders saved leads to the analysis choice; back returns to the folders',
    () async {
      library.isPermissionGranted = true;
      await onboarding().start();
      onboarding().foldersSaved();
      expect(state().step, OnboardingStep.analysis);

      onboarding().chooseAnalysis(OnboardingAnalysisChoice.notNow);
      expect(state().analysisChoice, OnboardingAnalysisChoice.notNow);

      onboarding().back();
      expect(state().step, OnboardingStep.folders);
      onboarding().back();
      expect(state().step, OnboardingStep.welcome);
    },
  );
}
