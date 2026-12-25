import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/pill_button.dart';

import 'onboarding_state.dart';
import 'onboarding_step_layout.dart';
import 'onboarding_view_model.dart';

/// Music access (design items 15 and 16): the ask, the denied state (Android will ask once
/// more) and the blocked state (only the app's settings can turn it on).
class MusicAccessStep extends ConsumerWidget {
  const MusicAccessStep({super.key, required this.state});

  final OnboardingState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final onboarding = ref.read(onboardingProvider.notifier);
    final ask = state.isAskingPermission ? null : onboarding.askPermission;
    return switch (state.musicAccess) {
      MusicAccessState.ask => OnboardingStepLayout(
        content: [
          OnboardingStepHeader(
            icon: AppIcons.libraryMusic,
            title: l10n.onboardingPermissionTitle,
            message: l10n.onboardingAccessBody,
          ),
          OnboardingFactList(
            facts: [
              (
                icon: AppIcons.musicNote,
                title: l10n.onboardingAccessFactOnlyAudio,
                hint: l10n.onboardingAccessFactOnlyAudioHint,
              ),
              (
                icon: AppIcons.lockIcon,
                title: l10n.onboardingAccessFactFilesKept,
                hint: l10n.onboardingAccessFactFilesKeptHint,
              ),
              (
                icon: AppIcons.smartphone,
                title: l10n.onboardingAccessFactNothingSent,
                hint: l10n.onboardingAccessFactNothingSentHint,
              ),
            ],
          ),
        ],
        buttons: [
          PillButton(label: l10n.onboardingAllowAccess, onPressed: ask),
        ],
      ),
      MusicAccessState.denied => OnboardingStepLayout(
        content: [
          OnboardingStepHeader(
            icon: AppIcons.folderOff,
            title: l10n.onboardingDeniedTitle,
            message: l10n.onboardingDeniedBody,
          ),
          OnboardingNote(icon: AppIcons.info, text: l10n.onboardingDeniedNote),
        ],
        buttons: [PillButton(label: l10n.onboardingTryAgain, onPressed: ask)],
      ),
      MusicAccessState.blocked => _BlockedStep(
        openAppSettings: ref.watch(onboardingAppSettingsOpenerProvider),
      ),
    };
  }
}

/// "Turn on music access in settings", with numbered steps and "Open app settings".
class _BlockedStep extends StatelessWidget {
  const _BlockedStep({required this.openAppSettings});

  /// Null shows the steps without the button.
  final Future<void> Function()? openAppSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final openSettingsLabel = l10n.onboardingOpenAppSettings;
    final permissions = l10n.onboardingAndroidPermissions;
    final musicAndAudio = l10n.onboardingAndroidMusicAndAudio;
    final allow = l10n.onboardingAndroidAllow;
    final steps = [
      boldPartsSpan(l10n.onboardingBlockedStepOpen(openSettingsLabel), [
        openSettingsLabel,
      ]),
      boldPartsSpan(
        l10n.onboardingBlockedStepPermissions(permissions, musicAndAudio),
        [permissions, musicAndAudio],
      ),
      boldPartsSpan(l10n.onboardingBlockedStepAllow(allow), [allow]),
    ];
    final open = openAppSettings;
    return OnboardingStepLayout(
      content: [
        OnboardingStepHeader(
          icon: AppIcons.settings,
          title: l10n.onboardingBlockedTitle,
          message: l10n.onboardingBlockedBody,
        ),
        _NumberedSteps(steps: steps),
      ],
      buttons: [
        if (open != null)
          PillButton(
            label: openSettingsLabel,
            icon: AppIcons.openInNew,
            onPressed: () => open(),
          ),
      ],
    );
  }
}

/// A numbered list in a card (prototype `.ob-steps`).
class _NumberedSteps extends StatelessWidget {
  const _NumberedSteps({required this.steps});

  final List<TextSpan> steps;

  static const double _stepGap = 6;

  /// The room of a step's number at the normal text size.
  static const double _numberWidth = 24;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final style = Theme.of(
      context,
    ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w400);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: AppRadii.cardRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, step) in steps.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: _stepGap),
              child: MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: MediaQuery.textScalerOf(context).scale(_numberWidth),
                      child: Text(
                        l10n.onboardingStepNumber(index + 1),
                        style: style?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(child: Text.rich(step, style: style)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
