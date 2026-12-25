import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/page_bar.dart';
import '../../core/widgets/settings_group.dart';
import '../../core/widgets/whole_words.dart';
import 'feature_list.dart';

/// "All features": one short card per feature, in groups. Opens from the feature tour's last page
/// and from Settings › About.
class AllFeaturesPage extends StatelessWidget {
  const AllFeaturesPage({super.key});

  static const EdgeInsets _introMargin = EdgeInsets.fromLTRB(24, 4, 24, 4);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final groups = featureGroups(l10n);
    final count = groups.fold(0, (sum, group) => sum + group.features.length);
    return PageScaffold(
      title: l10n.allFeaturesTitle,
      body: PageListView(
        children: [
          Padding(
            padding: _introMargin,
            child: Text(
              l10n.allFeaturesIntro(count),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
          for (final group in groups) ...[
            GroupLabel(group.label),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.listSide,
                0,
                AppSpacing.listSide,
                AppSpacing.md,
              ),
              child: Column(
                spacing: AppSpacing.sm,
                children: [for (final feature in group.features) _FeatureCard(feature)],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Prototype `.ft-card`.
class _FeatureCard extends StatelessWidget {
  const _FeatureCard(this.feature);

  final Feature feature;

  static const double _minHeight = 64;
  static const double _iconSize = 22;
  static const double _gap = 14;
  static const double _textGap = 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: AppRadii.cardRadius,
        ),
        child: Row(
          spacing: _gap,
          children: [
            OptionIconTile(child: Icon(feature.icon, size: _iconSize)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: _textGap,
                children: [
                  WholeWords(
                    child: Text(
                      feature.name,
                      style: context.appText.rowTitle.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  WholeWords(
                    child: Text(
                      feature.line,
                      style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
