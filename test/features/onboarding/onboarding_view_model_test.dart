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
    'the first no shows the denied state, the second the blocked state',
    () async {
      library.grantsPermissionOnRequest = false;
      await onboarding().start();
      await onboarding().askPermission();
      expect(state().musicAccess, MusicAccessState.denied);
      expect(state().step, OnboardingStep.permission);

      await onboarding().askPermission();
      expect(state().musicAccess, MusicAccessState.blocked);
      expect(state().step, OnboardingStep.permission);
      expect(library.permissionRequestCount, 2);
    },
  );

  test('a no for good from before this start shows the blocked state at once', () async {
    library.isPermissionBlocked = true;
    await onboarding().start();
    await onboarding().askPermission();
    expect(state().musicAccess, MusicAccessState.blocked);
    expect(library.permissionRequestCount, 0, reason: 'Android shows no dialog');
  });

  test('saying yes after one no moves on to the folders', () async {
    library.grantsPermissionOnRequest = false;
    await onboarding().start();
    await onboarding().askPermission();
    library.grantsPermissionOnRequest = true;
    await onboarding().askPermission();
    expect(state().step, OnboardingStep.folders);
    expect(state().musicAccess, MusicAccessState.ask);
  });

  test('turning access on in app settings moves on from blocked', () async {
    library.grantsPermissionOnRequest = false;
    await onboarding().start();
    await onboarding().askPermission();
    await onboarding().askPermission();

    await onboarding().recheckPermission();
    expect(state().step, OnboardingStep.permission);

    library.isPermissionGranted = true; // turned on in Android's app settings
    await onboarding().recheckPermission();
    expect(state().step, OnboardingStep.folders);
    expect(state().musicAccess, MusicAccessState.ask);
  });

  test(
    'folders saved leads to song analysis; back goes to the folders, then Welcome',
    () async {
      library.isPermissionGranted = true;
      await onboarding().start();
      onboarding().foldersSaved();
      expect(state().step, OnboardingStep.analysis);

      onboarding().back();
      expect(state().step, OnboardingStep.folders);
      onboarding().back();
      expect(state().step, OnboardingStep.welcome);
    },
  );

  test('with the AI features off there is no analysis step', () {
    expect(onboardingSteps(isAiEnabled: true), OnboardingStep.values);
    expect(onboardingSteps(isAiEnabled: false), [
      OnboardingStep.welcome,
      OnboardingStep.permission,
      OnboardingStep.folders,
    ]);
  });
}
