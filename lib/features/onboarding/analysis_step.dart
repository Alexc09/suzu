import 'package:flutter/material.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/pill_button.dart';

import 'onboarding_state.dart';
import 'onboarding_step_layout.dart';

/// Song analysis (design item 18, prototype `tonal-onboarding.js` `analysis`): what analysis
/// does, three facts, and when it should run: "Start now", "Only while charging" (the default)
/// or "Not now".
class AnalysisStep extends StatelessWidget {
  const AnalysisStep({
    super.key,
    required this.choice,
    required this.onChoose,
    required this.onDone,
  });

  final OnboardingAnalysisChoice choice;
  final ValueChanged<OnboardingAnalysisChoice> onChoose;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return OnboardingStepLayout(
      content: [
        OnboardingStepHeader(
          icon: AppIcons.autoAwesome,
          title: l10n.onboardingAnalysisTitle,
          message: l10n.onboardingAnalysisBody,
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
              hint: l10n.onboardingAnalysisFactBackgroundHint,
            ),
            (
              icon: AppIcons.bolt,
              title: l10n.onboardingAnalysisFactCharging,
              hint: l10n.onboardingAnalysisFactChargingHint,
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            AppSpacing.xl,
            AppSpacing.textSide,
            AppSpacing.sm,
          ),
          child: Semantics(
            header: true,
            child: Text(
              l10n.onboardingAnalysisQuestion,
              style: context.appText.groupLabel.copyWith(color: colors.primary),
            ),
          ),
        ),
        for (final (option, icon, title, hint) in [
          (
            OnboardingAnalysisChoice.startNow,
            AppIcons.playCircle,
            l10n.onboardingAnalysisStartNow,
            l10n.onboardingAnalysisStartNowHint,
          ),
          (
            OnboardingAnalysisChoice.onlyWhileCharging,
            AppIcons.batteryChargingFull,
            l10n.onboardingAnalysisWhileCharging,
            l10n.onboardingAnalysisWhileChargingHint,
          ),
          (
            OnboardingAnalysisChoice.notNow,
            AppIcons.schedule,
            l10n.onboardingAnalysisNotNow,
            l10n.onboardingAnalysisNotNowHint,
          ),
        ])
          _ChoiceCard(
            icon: icon,
            title: title,
            hint: hint,
            isSelected: option == choice,
            onTap: () => onChoose(option),
          ),
        if (choice != OnboardingAnalysisChoice.notNow)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              AppSpacing.xs,
              AppSpacing.textSide,
              0,
            ),
            child: Text(
              l10n.onboardingAnalysisNotificationsNote,
              style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
      ],
      buttons: [PillButton(label: l10n.onboardingDone, onPressed: onDone)],
    );
  }
}

/// A radio card (prototype `.ob-opt`): `surfaceContainer`, or `secondaryContainer` with a
/// `primary` border when picked.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.hint,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String hint;
  final bool isSelected;
  final VoidCallback onTap;

  static const double _minHeight = 72;
  static const double _borderWidth = 2;
  static const double _hintOpacity = 0.85;
  static const Duration _colorChange = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textColor = isSelected ? colors.onSecondaryContainer : colors.onSurface;
    final hintColor = isSelected
        ? colors.onSecondaryContainer.withValues(alpha: _hintOpacity)
        : colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        0,
        AppSpacing.listSide,
        AppSpacing.sm,
      ),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: isSelected,
        child: AnimatedContainer(
          duration: AppMotion.isReduced(context) ? Duration.zero : _colorChange,
          decoration: BoxDecoration(
            color: isSelected ? colors.secondaryContainer : colors.surfaceContainer,
            borderRadius: AppRadii.cardRadius,
            border: Border.all(
              width: _borderWidth,
              color: isSelected ? colors.primary : Colors.transparent,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: AppRadii.cardRadius,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _minHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        icon,
                        color: isSelected ? colors.onSecondaryContainer : colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: context.appText.rowTitle.copyWith(
                                fontWeight: FontWeight.w600,
                                color: textColor,
                              ),
                            ),
                            Text(hint, style: context.appText.note.copyWith(color: hintColor)),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Icon(
                        isSelected ? AppIcons.radioButtonChecked : AppIcons.radioButtonUnchecked,
                        color: isSelected ? colors.primary : colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
