import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../platform/models.dart';

/// The battery status card (design `battery-status`). Tonal designs only "Optimised"; the other
/// states use plain wording in the same card until the design agent adds them (brief item A1).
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
    // Tonal's warning amber is not a theme token yet, so the states use the scheme's roles.
    final (background, foreground) = switch (batteryUse) {
      BatteryUse.optimised => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      BatteryUse.unrestricted => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      BatteryUse.restricted => (colors.errorContainer, colors.onErrorContainer),
      BatteryUse.unknown => (colors.surfaceContainerHigh, colors.onSurface),
    };
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        18,
        AppSpacing.textSide,
        18,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadii.cardRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: _iconSize, fill: 1, color: foreground),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(color: foreground),
                ),
                const SizedBox(height: 6),
                Text(
                  body,
                  style: context.appText.note.copyWith(color: foreground),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
