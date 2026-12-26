import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import 'sound_styles.dart';

/// "Find your headphones" / "Headphone correction" (design `snd-aeq`).
/// On an output where headphone correction makes no sense (the phone speaker) it is greyed
/// out, cannot be tapped, and says why ([unavailableReason]).
class AutoEqRow extends StatelessWidget {
  const AutoEqRow({
    super.key,
    required this.appliedName,
    required this.onTap,
    this.unavailableReason,
  });

  /// "AutoEq · Sony WH-1000XM4 (oratory1990)", or null when none is applied.
  final String? appliedName;
  final VoidCallback onTap;

  /// "Only for headphones, not the phone speaker.", or null when correction can be used.
  final String? unavailableReason;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final name = appliedName;
    final reason = unavailableReason;
    final isAvailable = reason == null;
    final row = Material(
      color: colors.surfaceContainer,
      borderRadius: SoundSizes.largeRadius,
      child: Semantics(
        button: isAvailable ? true : null,
        child: InkWell(
          borderRadius: SoundSizes.largeRadius,
          onTap: isAvailable ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: SoundSizes.mainCardMinHeight),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: SoundSizes.iconTile,
                    height: SoundSizes.iconTile,
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: BorderRadius.circular(SoundSizes.iconTileRadius),
                    ),
                    child: Icon(AppIcons.headphones, color: colors.onSecondaryContainer),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name == null || !isAvailable
                              ? l10n.soundFindHeadphones
                              : l10n.soundHeadphoneCorrection,
                          style: context.appText.rowTitle.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          reason ?? name ?? l10n.soundFindHeadphonesSubtitle,
                          style: context.appText.rowSubtitle.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isAvailable) Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return isAvailable ? row : Opacity(opacity: _unavailableOpacity, child: row);
  }

  static const double _unavailableOpacity = 0.55;
}
