import 'package:flutter/foundation.dart';

/// The onboarding steps in order (brief §4A).
enum OnboardingStep { welcome, permission, folders, analysis }

/// When on-phone analysis should run once the app has it.
enum OnboardingAnalysisChoice { startNow, onlyWhileCharging, notNow }

@immutable
class OnboardingState {
  const OnboardingState({
    this.step = OnboardingStep.welcome,
    this.isPermissionDenied = false,
    this.isAskingPermission = false,
    this.analysisChoice = OnboardingAnalysisChoice.onlyWhileCharging,
  });

  final OnboardingStep step;

  /// The user said no to music access (the "denied" state of the permission step).
  final bool isPermissionDenied;
  final bool isAskingPermission;
  final OnboardingAnalysisChoice analysisChoice;

  OnboardingState copyWith({
    OnboardingStep? step,
    bool? isPermissionDenied,
    bool? isAskingPermission,
    OnboardingAnalysisChoice? analysisChoice,
  }) => OnboardingState(
    step: step ?? this.step,
    isPermissionDenied: isPermissionDenied ?? this.isPermissionDenied,
    isAskingPermission: isAskingPermission ?? this.isAskingPermission,
    analysisChoice: analysisChoice ?? this.analysisChoice,
  );

  @override
  bool operator ==(Object other) =>
      other is OnboardingState &&
      other.step == step &&
      other.isPermissionDenied == isPermissionDenied &&
      other.isAskingPermission == isAskingPermission &&
      other.analysisChoice == analysisChoice;

  @override
  int get hashCode =>
      Object.hash(step, isPermissionDenied, isAskingPermission, analysisChoice);
}
