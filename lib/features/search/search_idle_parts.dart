import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/dashed_border.dart';
import '../../data/database/enums.dart';
import '../../data/logic/labels.dart';
import 'search_view_model.dart';

/// What Search shows before typing (spec §4.9): recent searches, Browse by (AI), and the tip.

class RecentSearchesSection extends StatelessWidget {
  const RecentSearchesSection({
    super.key,
    required this.recent,
    required this.onPick,
    required this.onRemove,
    required this.onClearAll,
  });

  final List<String> recent;
  final ValueChanged<String> onPick;
  final ValueChanged<String> onRemove;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.textSide,
            AppSpacing.sm,
            AppSpacing.sm,
            0,
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.searchRecent,
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: colors.onSurface),
                  ),
                ),
              ),
              if (recent.isNotEmpty)
                TextButton(
                  onPressed: onClearAll,
                  child: Text(l10n.searchClear),
                ),
            ],
          ),
        ),
        if (recent.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              AppSpacing.sm,
              AppSpacing.textSide,
              AppSpacing.sm,
            ),
            child: Text(
              l10n.searchRecentEmpty,
              style: context.appText.note.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          )
        else
          for (final query in recent)
            InkWell(
              onTap: () => onPick(query),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppSpacing.textSide,
                  end: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Icon(AppIcons.history, color: colors.onSurfaceVariant),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Text(
                        query,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.appText.rowTitle,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.searchRemoveRecent(query),
                      onPressed: () => onRemove(query),
                      icon: Icon(
                        AppIcons.close,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class BrowseBySection extends StatelessWidget {
  const BrowseBySection({
    super.key,
    required this.browseBy,
    required this.onOpenLabel,
  });

  final BrowseBy browseBy;

  /// Null while no style or language page is wired: the chips are then not tappable.
  final void Function(LabelKind kind, String label)? onOpenLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            AppSpacing.xl,
            AppSpacing.textSide,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.searchBrowseBy,
                  style: textTheme.titleMedium?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const _AiGuessesTag(),
            ],
          ),
        ),
        if (browseBy.styles.isNotEmpty) ...[
          _ChipGroupLabel(l10n.searchBrowseStyles),
          _CountChips(labels: browseBy.styles, onOpenLabel: onOpenLabel),
        ],
        if (browseBy.languages.isNotEmpty) ...[
          _ChipGroupLabel(l10n.searchBrowseLanguages),
          _CountChips(labels: browseBy.languages, onOpenLabel: onOpenLabel),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            AppSpacing.md,
            AppSpacing.textSide,
            0,
          ),
          child: Text(
            browseBy.isAnalysing
                ? l10n.searchBrowseNoteSoFar(browseBy.analysedSongCount)
                : l10n.searchBrowseNote(browseBy.songCount),
            style: context.appText.note.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _AiGuessesTag extends StatelessWidget {
  const _AiGuessesTag();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CustomPaint(
      painter: DashedBorderPainter(
        color: colors.outlineVariant,
        radius: AppRadii.chip,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 2,
        ),
        child: Text(
          AppLocalizations.of(context).searchAiGuesses,
          style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
        ),
      ),
    );
  }
}

class _ChipGroupLabel extends StatelessWidget {
  const _ChipGroupLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.textSide,
      AppSpacing.sm,
      AppSpacing.textSide,
      AppSpacing.sm,
    ),
    child: Text(
      text,
      style: context.appText.groupLabel.copyWith(color: context.colors.primary),
    ),
  );
}

/// Count chips (spec §2): 40 high, radius 12, `surfaceContainer`, label + count in a pill.
class _CountChips extends StatelessWidget {
  const _CountChips({required this.labels, required this.onOpenLabel});

  final List<LabelCount> labels;
  final void Function(LabelKind kind, String label)? onOpenLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final label in labels)
            Semantics(
              button: onOpenLabel != null,
              label: l10n.searchChipLabel(
                labelDisplayName(label.kind, label.label),
                label.songCount,
              ),
              excludeSemantics: true,
              child: Material(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(AppRadii.cover),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadii.cover),
                  onTap: onOpenLabel == null
                      ? null
                      : () => onOpenLabel!(label.kind, label.label),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.minTouchTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            labelDisplayName(label.kind, label.label),
                            style: context.appText.filterChip,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: AppRadii.pillRadius,
                            ),
                            child: Text(
                              '${label.songCount}',
                              style: context.appText.note.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The dashed tip card at the bottom.
class SearchTipCard extends StatelessWidget {
  const SearchTipCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        AppSpacing.xl,
        AppSpacing.listSide,
        0,
      ),
      child: CustomPaint(
        painter: DashedBorderPainter(
          color: colors.outlineVariant,
          radius: AppRadii.card,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(AppIcons.tipsAndUpdates, color: colors.primary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).searchTip,
                  style: context.appText.note.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
