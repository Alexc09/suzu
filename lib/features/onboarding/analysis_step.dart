import 'package:flutter/material.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/pill_button.dart';

import 'onboarding_step_layout.dart';

/// Song analysis (design item 18), said honestly: milestone 1 can't analyse on the phone, so the
/// step keeps the note that points to importing saved tags, and offers no "Start now" choice.
class AnalysisStep extends StatelessWidget {
  const AnalysisStep({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OnboardingStepLayout(
      content: [
        OnboardingStepHeader(
          icon: AppIcons.autoAwesome,
          title: l10n.onboardingAnalysisTitle,
          message: l10n.onboardingAnalysisBody,
        ),
        OnboardingNote(
          icon: AppIcons.info,
          text: l10n.onboardingAnalysisNotYet,
        ),
        const SizedBox(height: AppSpacing.xs),
        OnboardingFactList(
          facts: [
            (
              icon: AppIcons.smartphone,
              title: l10n.onboardingAnalysisFactOnPhone,
              hint: l10n.onboardingAnalysisFactOnPhoneHint,
            ),
            (
              icon: AppIcons.refresh,
              title: l10n.onboardingAnalysisFactBackground,
              hint: null,
            ),
            (
              icon: AppIcons.bolt,
              title: l10n.onboardingAnalysisFactCharging,
              hint: null,
            ),
          ],
        ),
      ],
      buttons: [PillButton(label: l10n.onboardingDone, onPressed: onDone)],
    );
  }
}
