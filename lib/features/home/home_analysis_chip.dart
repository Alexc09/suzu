import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';

/// How far the analysis is (spec §2 "Analysis chip"): a progress ring, "212 of 646 songs
/// analysed", a chevron that opens one paragraph, and × to hide it.
class HomeAnalysisChip extends StatelessWidget {
  const HomeAnalysisChip({
    super.key,
    required this.analysedCount,
    required this.songCount,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.onHide,
  });

  final int analysedCount;
  final int songCount;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;
  final VoidCallback onHide;

  static const double _ringSize = 18;
  static const double _ringStroke = 2.5;
  static const double _chevronSize = 20;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final progress = songCount == 0 ? 0.0 : analysedCount / songCount;
    // A chip that hugs its text, with × beside it, like the prototype (spec §2 "Analysis chip").
    final chip = DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadii.cover),
      ),
      child: Pressable(
        onTap: onToggleExpanded,
        pressedScale: 1,
        borderRadius: BorderRadius.circular(AppRadii.cover),
        semanticLabel: l10n.homeAnalysisProgress(analysedCount, songCount),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.md,
              end: AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: _ringSize,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: _ringStroke,
                    color: colors.primary,
                    backgroundColor: colors.outlineVariant,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    l10n.homeAnalysisProgress(analysedCount, songCount),
                    style: textTheme.labelLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  isExpanded ? AppIcons.expandLess : AppIcons.expandMore,
                  size: _chevronSize,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        12,
        AppSpacing.listSide,
        4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(child: chip),
              IconButton(
                onPressed: onHide,
                tooltip: l10n.homeAnalysisHide,
                icon: Icon(AppIcons.close, color: colors.onSurfaceVariant),
              ),
            ],
          ),
          if (isExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xs,
                AppSpacing.sm,
                AppSpacing.xs,
                0,
              ),
              child: Text(
                l10n.homeAnalysisDetail,
                style: context.appText.note.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
