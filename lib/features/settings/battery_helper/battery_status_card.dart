import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../platform/models.dart';

/// The battery status card (design `battery-status`, `-unrestricted`, `-unknown`). Tonal has no
/// "Restricted" state yet (brief item A1), so that one keeps plain wording in the same card.
class BatteryStatusCard extends StatelessWidget {
  const BatteryStatusCard({super.key, required this.batteryUse});

  final BatteryUse batteryUse;

  static const double _iconSize = 28;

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
        AppIcons.batteryAlert,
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
    // Unrestricted the calm card, "couldn't check" the plain promise card. Restricted has no
    // design yet, so it uses the error colours: it is worse than Optimised.
    final appColors = AppColors.of(context);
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
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 18, AppSpacing.textSide, 18),
      decoration: BoxDecoration(color: background, borderRadius: AppRadii.cardRadius),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: _iconSize, fill: isIconFilled ? 1 : 0, color: foreground),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium?.copyWith(color: foreground)),
                const SizedBox(height: 6),
                Text(body, style: context.appText.note.copyWith(color: bodyColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
