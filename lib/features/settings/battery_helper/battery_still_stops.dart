import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';

/// "Still stops? See the steps" (design `battery-still-stops`): when Android already lets the
/// app run (Unrestricted), the battery settings button and the brand steps fold away under this
/// row, because some phones (Xiaomi, Samsung's sleeping apps) still stop music.
class BatteryStillStopsRow extends StatelessWidget {
  const BatteryStillStopsRow({super.key, required this.isOpen, required this.onToggle});

  final bool isOpen;
  final VoidCallback onToggle;

  static const double _minHeight = 64;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        AppSpacing.lg,
        AppSpacing.listSide,
        AppSpacing.sm,
      ),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: colors.surfaceContainer, borderRadius: AppRadii.cardRadius),
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          button: true,
          expanded: isOpen,
          child: InkWell(
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Icon(isOpen ? AppIcons.expandLess : AppIcons.expandMore, color: colors.primary),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.batteryStillStopsTitle,
                            style: context.appText.rowTitle.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.batteryStillStopsSubtitle,
                            style: context.appText.rowSubtitle.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
