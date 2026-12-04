import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/wordmark_slot.dart';

import 'onboarding_state.dart';
import 'onboarding_view_model.dart';

/// A step's icon, title (announced as a header) and text.
class StepHeader extends StatelessWidget {
  const StepHeader({
    super.key,
    required this.title,
    required this.message,
    this.icon,
  });

  final String title;
  final String message;
  final IconData? icon;

  static const double _iconSize = 48;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        AppSpacing.sm,
        AppSpacing.textSide,
        20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: _iconSize, color: colors.primary),
            const SizedBox(height: AppSpacing.lg),
          ],
          Semantics(
            header: true,
            child: Text(
              title,
              style: textTheme.headlineMedium?.copyWith(
                color: colors.onSurface,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            message,
            style: textTheme.bodyLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// A scrolling step with its buttons pinned at the bottom.
class _StepLayout extends StatelessWidget {
  const _StepLayout({required this.content, required this.buttons});

  final List<Widget> content;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(child: ListView(children: content)),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.listSide,
          AppSpacing.sm,
          AppSpacing.listSide,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, button) in buttons.indexed) ...[
              if (index > 0) const SizedBox(height: AppSpacing.sm),
              button,
            ],
          ],
        ),
      ),
    ],
  );
}

class WelcomeStep extends StatelessWidget {
  const WelcomeStep({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _StepLayout(
      content: [
        const Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            AppSpacing.xl,
            AppSpacing.textSide,
            AppSpacing.xl,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: WordmarkSlot(),
          ),
        ),
        StepHeader(
          icon: AppIcons.graphicEq,
          title: l10n.onboardingWelcomeTitle,
          message: l10n.onboardingWelcomeMessage,
        ),
      ],
      buttons: [
        PillButton(label: l10n.onboardingGetStarted, onPressed: onStart),
      ],
    );
  }
}

/// Music access: the ask, and the denied state with the way to Android's app settings.
class PermissionStep extends ConsumerWidget {
  const PermissionStep({super.key, required this.state});

  final OnboardingState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final onboarding = ref.read(onboardingProvider.notifier);
    final openAppSettings = ref.watch(onboardingAppSettingsOpenerProvider);
    final ask = state.isAskingPermission ? null : onboarding.askPermission;
    if (!state.isPermissionDenied) {
      return _StepLayout(
        content: [
          StepHeader(
            icon: AppIcons.libraryMusic,
            title: l10n.onboardingPermissionTitle,
            message: l10n.onboardingPermissionMessage,
          ),
        ],
        buttons: [
          PillButton(label: l10n.onboardingAllowAccess, onPressed: ask),
        ],
      );
    }
    return _StepLayout(
      content: [
        StepHeader(
          icon: AppIcons.folderOff,
          title: l10n.onboardingDeniedTitle,
          message: l10n.onboardingDeniedMessage,
        ),
      ],
      buttons: [
        if (openAppSettings != null)
          PillButton(
            label: l10n.onboardingOpenAppSettings,
            onPressed: openAppSettings,
          ),
        PillButton(
          label: l10n.onboardingTryAgain,
          style: openAppSettings == null
              ? PillButtonStyle.filled
              : PillButtonStyle.outline,
          onPressed: ask,
        ),
      ],
    );
  }
}

/// The analysis choice, said honestly: milestone 1 cannot analyse on the phone, so the choice is
/// kept for later and the screen points to importing saved tags instead.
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
    final textTheme = Theme.of(context).textTheme;
    final options = [
      (
        OnboardingAnalysisChoice.startNow,
        l10n.onboardingAnalysisStartNow,
        l10n.onboardingAnalysisStartNowHint,
      ),
      (
        OnboardingAnalysisChoice.onlyWhileCharging,
        l10n.onboardingAnalysisWhileCharging,
        l10n.onboardingAnalysisWhileChargingHint,
      ),
      (
        OnboardingAnalysisChoice.notNow,
        l10n.onboardingAnalysisNotNow,
        l10n.onboardingAnalysisNotNowHint,
      ),
    ];
    return _StepLayout(
      content: [
        StepHeader(
          icon: AppIcons.autoAwesome,
          title: l10n.onboardingAnalysisTitle,
          message: l10n.onboardingAnalysisMessage,
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: AppRadii.cardRadius,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(AppIcons.info, color: colors.onSecondaryContainer),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  l10n.onboardingAnalysisNotYet,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            20,
            AppSpacing.textSide,
            AppSpacing.xs,
          ),
          child: Semantics(
            header: true,
            child: Text(
              l10n.onboardingAnalysisQuestion,
              style: context.appText.groupLabel.copyWith(color: colors.primary),
            ),
          ),
        ),
        RadioGroup<OnboardingAnalysisChoice>(
          groupValue: choice,
          onChanged: (value) {
            if (value != null) onChoose(value);
          },
          child: Column(
            children: [
              for (final (value, title, hint) in options)
                RadioListTile<OnboardingAnalysisChoice>(
                  value: value,
                  controlAffinity: ListTileControlAffinity.trailing,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.textSide,
                  ),
                  title: Text(title, style: context.appText.rowTitle),
                  subtitle: Text(
                    hint,
                    style: context.appText.rowSubtitle.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
      buttons: [PillButton(label: l10n.onboardingDone, onPressed: onDone)],
    );
  }
}
