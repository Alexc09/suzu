import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/platform/providers.dart';

import 'onboarding_state.dart';

/// Opens this app's page in Android's settings, where a denied permission can be turned on.
/// Null shows the steps in words only (tests use it).
final onboardingAppSettingsOpenerProvider = Provider<Future<void> Function()?>(
  (ref) => ref.watch(systemServiceProvider).openAppSettings,
);

/// Counts the present songs, for "All set. Analysing 646 songs in the background."
final onboardingSongCountProvider = Provider<Future<int> Function()>(
  (ref) => ref.watch(libraryRepositoryProvider).presentSongCount,
);

/// The onboarding flow. Page state: freed when onboarding closes.
final onboardingProvider =
    NotifierProvider.autoDispose<OnboardingViewModel, OnboardingState>(
      OnboardingViewModel.new,
    );

/// Android (11 and later) shows its permission dialog at most this many times; after that a
/// request returns "no" without asking. The bridge can't tell the two apart yet, so the denials
/// are counted here.
const int androidPermissionAskLimit = 2;

/// The steps shown, in order: no analysis step with the AI features off (design item 17).
List<OnboardingStep> onboardingSteps({required bool isAiEnabled}) => [
  for (final step in OnboardingStep.values)
    if (isAiEnabled || step != OnboardingStep.analysis) step,
];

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

  /// Shows Android's permission dialog. A "no" shows the denied state the first time and the
  /// blocked state after Android's last ask.
  Future<void> askPermission() async {
    if (state.isAskingPermission) return;
    state = state.copyWith(isAskingPermission: true);
    final isGranted = await ref
        .read(libraryServiceProvider)
        .requestAudioPermission();
    if (!ref.mounted) return;
    if (isGranted) {
      state = state.copyWith(
        isAskingPermission: false,
        musicAccess: MusicAccessState.ask,
        step: OnboardingStep.folders,
      );
      return;
    }
    final denialCount = state.denialCount + 1;
    state = state.copyWith(
      isAskingPermission: false,
      denialCount: denialCount,
      musicAccess: denialCount >= androidPermissionAskLimit
          ? MusicAccessState.blocked
          : MusicAccessState.denied,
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
      musicAccess: MusicAccessState.ask,
    );
  }

  /// The folders are saved and the first scan started.
  void foldersSaved() => state = state.copyWith(step: OnboardingStep.analysis);

  /// Song analysis › "Start now", "Only while charging" or "Not now".
  void chooseAnalysis(OnboardingAnalysisChoice choice) =>
      state = state.copyWith(analysisChoice: choice);

  /// Asks Android 13+ for notifications when [choice] turns song analysis on: its progress shows
  /// as a notification. Asked here, not with music access, so each ask comes with its reason.
  Future<void> askNotificationsFor(OnboardingAnalysisChoice choice) async {
    if (choice == OnboardingAnalysisChoice.notNow) return;
    await ref.read(libraryServiceProvider).requestNotificationPermission();
  }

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
