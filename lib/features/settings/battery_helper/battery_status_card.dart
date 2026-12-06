import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../platform/models.dart';

/// The battery status card (design `battery-status`, `-unrestricted`, `-restricted`, `-unknown`).
/// Restricted is the red error card with its own "Open battery settings" button inside.
class BatteryStatusCard extends StatelessWidget {
  const BatteryStatusCard({super.key, required this.batteryUse, required this.onOpenSettings});

  final BatteryUse batteryUse;

  /// The Restricted card's own button; the other states have the button under the card.
  final VoidCallback onOpenSettings;

  static const double _iconSize = 28;

  /// Design `.stg-card.stg-err > .ms` (tonal-dev.css): the red card's icon is 24.
  static const double _errorIconSize = 24;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final (icon, title, body) = switch (batteryUse) {
      BatteryUse.optimised => (
        AppIcons.batteryAlert,
        l10n.batteryUseOptimisedTitle,
        l10n.batteryUseOptimisedBody,
      ),
      BatteryUse.unrestricted => (
        AppIcons.batteryFull,
        l10n.batteryUseUnrestrictedTitle,
        l10n.batteryUseUnrestrictedBody,
      ),
      BatteryUse.restricted => (
        AppIcons.batteryError,
        l10n.batteryUseRestrictedTitle,
        l10n.batteryUseRestrictedBody,
      ),
      BatteryUse.unknown => (
        AppIcons.batteryUnknown,
        l10n.batteryUseUnknownTitle,
        l10n.batteryUseUnknownBody,
      ),
    };
    // Design states (tonal-settings.js `renderBattery`): Optimised is the amber caution card,
    // Unrestricted the calm card, Restricted the red error card with a red icon, "couldn't
    // check" the plain promise card.
    final appColors = AppColors.of(context);
    final isRestricted = batteryUse == BatteryUse.restricted;
    final (background, foreground, bodyColor) = switch (batteryUse) {
      BatteryUse.optimised => (
        appColors.cautionContainer,
        appColors.onCautionContainer,
        appColors.onCautionContainer,
      ),
      BatteryUse.unrestricted => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
        colors.onSecondaryContainer,
      ),
      BatteryUse.restricted => (
        colors.errorContainer,
        colors.onErrorContainer,
        colors.onErrorContainer,
      ),
      BatteryUse.unknown => (
        colors.surfaceContainerHigh,
        colors.onSurface,
        colors.onSurfaceVariant,
      ),
    };
    final isIconFilled = batteryUse != BatteryUse.unknown;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 18, AppSpacing.textSide, 18),
      decoration: BoxDecoration(color: background, borderRadius: AppRadii.cardRadius),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: isRestricted ? _errorIconSize : _iconSize,
            fill: isIconFilled ? 1 : 0,
            color: isRestricted ? colors.error : foreground,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Design: 650 15/20 body font (tonal-settings.css:20); the red Restricted card
                // 650 16/22 Figtree (tonal-dev.css:16).
                Text(
                  title,
                  style: isRestricted
                      ? context.appText.statsCardTitle.copyWith(color: foreground)
                      : context.appText.rowTitle.copyWith(
                          color: foreground,
                          fontWeight: AppFontWeights.semiBoldPlus,
                        ),
                ),
                const SizedBox(height: 6),
                Text(body, style: context.appText.note.copyWith(color: bodyColor)),
                if (isRestricted) ...[
                  const SizedBox(height: AppSpacing.md),
                  PillButton(
                    label: l10n.batteryOpenSettings,
                    icon: AppIcons.openInNew,
                    style: PillButtonStyle.filledError,
                    height: AppSizes.pillButtonErrorCardHeight,
                    onPressed: onOpenSettings,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
