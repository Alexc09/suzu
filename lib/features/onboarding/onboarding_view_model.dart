import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/platform/providers.dart';

import 'onboarding_state.dart';

/// Opens this app's page in Android's settings, where a denied permission can be turned on.
/// Null until the bridge offers it (lib/app fills it in); the denied state then shows the steps
/// in words only.
final onboardingAppSettingsOpenerProvider = Provider<Future<void> Function()?>(
  (ref) => null,
);

/// The onboarding flow. Page state: freed when onboarding closes.
final onboardingProvider =
    NotifierProvider.autoDispose<OnboardingViewModel, OnboardingState>(
      OnboardingViewModel.new,
    );

class OnboardingViewModel extends Notifier<OnboardingState> {
  @override
  OnboardingState build() => const OnboardingState();

  /// Welcome › Get started. Skips the permission step when access is already on.
  Future<void> start() async {
    final hasAccess = await ref
        .read(libraryServiceProvider)
        .hasAudioPermission();
    if (!ref.mounted) return;
    state = state.copyWith(
      step: hasAccess ? OnboardingStep.folders : OnboardingStep.permission,
    );
  }

  /// Shows Android's permission dialog.
  Future<void> askPermission() async {
    if (state.isAskingPermission) return;
    state = state.copyWith(isAskingPermission: true);
    final isGranted = await ref
        .read(libraryServiceProvider)
        .requestAudioPermission();
    if (!ref.mounted) return;
    state = state.copyWith(
      isAskingPermission: false,
      isPermissionDenied: !isGranted,
      step: isGranted ? OnboardingStep.folders : OnboardingStep.permission,
    );
  }

  /// Back from Android's app settings: moves on if access was turned on there.
  Future<void> recheckPermission() async {
    if (state.step != OnboardingStep.permission) return;
    final hasAccess = await ref
        .read(libraryServiceProvider)
        .hasAudioPermission();
    if (!ref.mounted || !hasAccess) return;
    state = state.copyWith(
      step: OnboardingStep.folders,
      isPermissionDenied: false,
    );
  }

  /// The folders are saved and the first scan started.
  void foldersSaved() => state = state.copyWith(step: OnboardingStep.analysis);

  void chooseAnalysis(OnboardingAnalysisChoice choice) =>
      state = state.copyWith(analysisChoice: choice);

  /// One step back; the permission step is skipped once access is on.
  void back() {
    state = state.copyWith(
      step: switch (state.step) {
        OnboardingStep.welcome ||
        OnboardingStep.permission => OnboardingStep.welcome,
        OnboardingStep.folders => OnboardingStep.welcome,
        OnboardingStep.analysis => OnboardingStep.folders,
      },
    );
  }
}
