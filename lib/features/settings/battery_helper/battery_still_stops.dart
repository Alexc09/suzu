import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/option_rows.dart';

/// "Still stops? See the steps" (design `battery-still-stops`): when Android already lets the
/// app run (Unrestricted), the battery settings button and the brand steps fold away under this
/// row, because some phones (Xiaomi, Samsung's sleeping apps) still stop music.
class BatteryStillStopsRow extends StatelessWidget {
  const BatteryStillStopsRow({super.key, required this.isOpen, required this.onToggle});

  final bool isOpen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OptionList(
      top: AppSpacing.lg,
      bottom: AppSpacing.sm,
      children: [
        Semantics(
          button: true,
          expanded: isOpen,
          child: OptionRow(
            icon: isOpen ? AppIcons.expandLess : AppIcons.expandMore,
            title: l10n.batteryStillStopsTitle,
            subtitle: l10n.batteryStillStopsSubtitle,
            isAction: true,
            onTap: onToggle,
          ),
        ),
      ],
    );
  }
}
