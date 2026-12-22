import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';

import 'analysis_step.dart';
import 'music_access_step.dart';
import 'onboarding_state.dart';
import 'onboarding_step_layout.dart';
import 'onboarding_view_model.dart';
import 'welcome_step.dart';

/// Builds the "Pick music folders" step body (library_scan's `MusicFolderPickerStep`): [header]
/// on top, a [continueLabel] button that saves the folders, starts the scan and calls [onSaved].
typedef OnboardingFolderStepBuilder =
    Widget Function(
      BuildContext context, {
      required Widget header,
      required String continueLabel,
      required VoidCallback onSaved,
    });

/// First start (brief §4A, design items 14–18): welcome, music access (with its denied and
/// blocked states), music folders and song analysis. With the AI features off the folders step
/// is the last one. lib/app shows it until onboarding is finished and saves the result in
/// [onFinished].
class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({
    super.key,
    required this.folderStep,
    required this.onFinished,
  });

  final OnboardingFolderStepBuilder folderStep;
  final Future<void> Function(OnboardingAnalysisChoice choice) onFinished;

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  // Coming back from Android's app settings: check whether access was turned on there.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () => ref.read(onboardingProvider.notifier).recheckPermission(),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle; // Starts listening.
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Shows the matching "All set." snackbar, then finishes. The app's root ScaffoldMessenger
  /// moves the snackbar to the main screen when onboarding closes.
  Future<void> _finishWithAnalysis(OnboardingAnalysisChoice choice) async {
    final l10n = AppLocalizations.of(context);
    await ref.read(onboardingProvider.notifier).askNotificationsFor(choice);
    if (!mounted) return;
    final songCount = ref.read(onboardingSongCountProvider)() ?? 0;
    showAppSnackBar(
      context,
      message: switch (choice) {
        OnboardingAnalysisChoice.startNow when songCount > 0 => l10n.onboardingDoneAnalysingNow(
          songCount,
        ),
        OnboardingAnalysisChoice.startNow => l10n.onboardingDoneAnalysing,
        OnboardingAnalysisChoice.onlyWhileCharging =>
          l10n.onboardingDoneWhenCharging,
        OnboardingAnalysisChoice.notNow => l10n.onboardingDoneNotNow,
      },
    );
    await widget.onFinished(choice);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(onboardingProvider);
    final onboarding = ref.read(onboardingProvider.notifier);
    final isAiEnabled = ref.watch(aiEnabledProvider);
    final steps = onboardingSteps(isAiEnabled: isAiEnabled);
    final l10n = AppLocalizations.of(context);
    final Widget body = switch (state.step) {
      OnboardingStep.welcome => WelcomeStep(onStart: onboarding.start),
      OnboardingStep.permission => MusicAccessStep(state: state),
      OnboardingStep.folders => widget.folderStep(
        context,
        header: OnboardingStepHeader(
          icon: AppIcons.folderOpen,
          title: l10n.onboardingFoldersTitle,
          message: l10n.onboardingFoldersBody,
        ),
        // With the AI features off there is no analysis step: the folders finish onboarding.
        continueLabel: isAiEnabled
            ? l10n.onboardingContinue
            : l10n.onboardingDone,
        onSaved: isAiEnabled
            ? onboarding.foldersSaved
            : () => widget.onFinished(OnboardingAnalysisChoice.notNow),
      ),
      OnboardingStep.analysis => AnalysisStep(
        choice: state.analysisChoice,
        onChoose: onboarding.chooseAnalysis,
        onDone: () => _finishWithAnalysis(state.analysisChoice),
      ),
    };
    return PopScope(
      canPop: state.step == OnboardingStep.welcome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onboarding.back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StepBar(
                stepNumber: steps.indexOf(state.step) + 1,
                stepCount: steps.length,
                showsBack: state.step != OnboardingStep.welcome,
                onBack: onboarding.back,
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// Back button and progress dots above every step (prototype `.ob-bar`). Screen readers hear
/// "Step 2 of 4".
class _StepBar extends StatelessWidget {
  const _StepBar({
    required this.stepNumber,
    required this.stepCount,
    required this.showsBack,
    required this.onBack,
  });

  final int stepNumber;
  final int stepCount;
  final bool showsBack;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: AppSizes.topBarHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.topBarSidePadding,
        ),
        child: Row(
          children: [
            SizedBox.square(
              dimension: AppSizes.iconButton,
              child: showsBack
                  ? IconButton(
                      onPressed: onBack,
                      tooltip: l10n.back,
                      icon: const Icon(AppIcons.arrowBack),
                    )
                  : null,
            ),
            Expanded(
              child: Center(
                child: Semantics(
                  label: l10n.onboardingStepOf(stepNumber, stepCount),
                  child: ExcludeSemantics(
                    child: _ProgressDots(
                      stepNumber: stepNumber,
                      stepCount: stepCount,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSizes.iconButton),
          ],
        ),
      ),
    );
  }
}

/// One dot per step: the current one is a wide pill, done ones are tinted (prototype `.ob-dots`).
class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.stepNumber, required this.stepCount});

  final int stepNumber;
  final int stepCount;

  static const double _dotSize = 8;
  static const double _currentWidth = 24;
  static const double _doneTint = 0.55;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final doneColor = Color.lerp(
      colors.outlineVariant,
      colors.primary,
      _doneTint,
    );
    final spring = AppMotion.standard;
    final isReducedMotion = MediaQuery.disableAnimationsOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var number = 1; number <= stepCount; number++) ...[
          if (number > 1) const SizedBox(width: AppSpacing.sm),
          AnimatedContainer(
            duration: isReducedMotion ? Duration.zero : spring.settleDuration,
            curve: spring.curve,
            width: number == stepNumber ? _currentWidth : _dotSize,
            height: _dotSize,
            decoration: BoxDecoration(
              color: number == stepNumber
                  ? colors.primary
                  : number < stepNumber
                  ? doneColor
                  : colors.outlineVariant,
              borderRadius: BorderRadius.circular(_dotSize / 2),
            ),
          ),
        ],
      ],
    );
  }
}
