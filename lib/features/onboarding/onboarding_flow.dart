import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';

import 'onboarding_state.dart';
import 'onboarding_steps.dart';
import 'onboarding_view_model.dart';

/// Builds the "Pick music folders" step body (library_scan's `MusicFolderPickerStep`): [header]
/// on top, a [continueLabel] button that saves the folders, starts the scan and calls [onSaved].
typedef OnboardingFolderStepBuilder =
    Widget Function(
      BuildContext context, {
      required Widget header,
      required String continueLabel,
      required VoidCallback onSaved,
    });

/// First start (brief §4A): welcome, music permission (with a denied state), music folders and
/// the analysis choice. lib/app shows it until onboarding is finished and saves the result in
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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(onboardingProvider);
    final onboarding = ref.read(onboardingProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final Widget body = switch (state.step) {
      OnboardingStep.welcome => WelcomeStep(onStart: onboarding.start),
      OnboardingStep.permission => PermissionStep(state: state),
      OnboardingStep.folders => widget.folderStep(
        context,
        header: StepHeader(
          title: l10n.onboardingFoldersTitle,
          message: l10n.onboardingFoldersMessage,
        ),
        continueLabel: l10n.onboardingContinue,
        onSaved: onboarding.foldersSaved,
      ),
      OnboardingStep.analysis => AnalysisStep(
        choice: state.analysisChoice,
        onChoose: onboarding.chooseAnalysis,
        onDone: () => widget.onFinished(state.analysisChoice),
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
              _StepBar(step: state.step, onBack: onboarding.back),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// Back button and "Step 2 of 4" above every step after the welcome.
class _StepBar extends StatelessWidget {
  const _StepBar({required this.step, required this.onBack});

  final OnboardingStep step;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stepCount = OnboardingStep.values.length;
    final isFirst = step == OnboardingStep.welcome;
    return SizedBox(
      height: AppSizes.topBarHeight,
      child: Row(
        children: [
          const SizedBox(width: AppSizes.topBarSidePadding),
          if (!isFirst)
            IconButton(
              onPressed: onBack,
              tooltip: l10n.back,
              icon: const Icon(AppIcons.arrowBack),
            ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.textSide,
            ),
            child: Text(
              l10n.onboardingStepOf(step.index + 1, stepCount),
              style: context.appText.note.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
