import 'package:flutter/foundation.dart';

/// The onboarding steps in order (brief §4A). With the AI features off there is no analysis step.
enum OnboardingStep { welcome, permission, folders, analysis }

/// When on-phone analysis should run once the app has it.
enum OnboardingAnalysisChoice { startNow, onlyWhileCharging, notNow }

/// What the music access step shows (design item 16).
enum MusicAccessState {
  /// Not asked yet: "Allow music access".
  ask,

  /// The user said no once; Android will ask one more time: "Music access is off".
  denied,

  /// Android won't ask again; access can only be turned on in the app's settings.
  blocked,
}

@immutable
class OnboardingState {
  const OnboardingState({
    this.step = OnboardingStep.welcome,
    this.musicAccess = MusicAccessState.ask,
    this.denialCount = 0,
    this.isAskingPermission = false,
    this.analysisChoice = OnboardingAnalysisChoice.onlyWhileCharging,
    this.hasReachedFolders = false,
  });

  final OnboardingStep step;
  final MusicAccessState musicAccess;

  /// How many times the user said no to music access during this onboarding.
  final int denialCount;
  final bool isAskingPermission;
  final OnboardingAnalysisChoice analysisChoice;

  /// The folders step was shown (music access is on). From then on lib/app keeps the folder
  /// ticks while the user steps back and forth, until onboarding closes.
  final bool hasReachedFolders;

  OnboardingState copyWith({
    OnboardingStep? step,
    MusicAccessState? musicAccess,
    int? denialCount,
    bool? isAskingPermission,
    OnboardingAnalysisChoice? analysisChoice,
  }) => OnboardingState(
    step: step ?? this.step,
    musicAccess: musicAccess ?? this.musicAccess,
    denialCount: denialCount ?? this.denialCount,
    isAskingPermission: isAskingPermission ?? this.isAskingPermission,
    analysisChoice: analysisChoice ?? this.analysisChoice,
    hasReachedFolders: hasReachedFolders || (step ?? this.step) == OnboardingStep.folders,
  );

  @override
  bool operator ==(Object other) =>
      other is OnboardingState &&
      other.step == step &&
      other.musicAccess == musicAccess &&
      other.denialCount == denialCount &&
      other.isAskingPermission == isAskingPermission &&
      other.analysisChoice == analysisChoice &&
      other.hasReachedFolders == hasReachedFolders;

  @override
  int get hashCode => Object.hash(
    step,
    musicAccess,
    denialCount,
    isAskingPermission,
    analysisChoice,
    hasReachedFolders,
  );
}
