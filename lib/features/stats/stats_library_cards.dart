import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/dashed_border.dart';
import 'stats_library.dart';
import 'stats_card.dart';

/// `.st-card.hero`: the song total in big numbers on `secondaryContainer`.
class LibraryTotalCard extends StatelessWidget {
  const LibraryTotalCard({super.key, required this.songCount});

  final int songCount;

  /// `.st-lb`: 14/20, 6 below the number, at 85 %.
  static const double _labelGap = 6;
  static const double _labelOpacity = 0.85;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final onCard = colors.onSecondaryContainer;
    return StatsCard(
      color: colors.secondaryContainer,
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$songCount',
              style: textTheme.displayMedium?.copyWith(
                color: onCard,
                fontFeatures: AppFonts.tabularFigures,
              ),
            ),
            const SizedBox(height: _labelGap),
            Text(
              l10n.statsSongsOnPhone(songCount),
              style: textTheme.bodyMedium?.copyWith(color: onCard.withValues(alpha: _labelOpacity)),
            ),
          ],
        ),
      ),
    );
  }
}

/// `.st-tag`: "So far" in a dashed box, while not every song is analysed.
class _SoFarTag extends StatelessWidget {
  const _SoFarTag();

  static const EdgeInsets _padding = EdgeInsets.symmetric(vertical: 5, horizontal: 8);
  static const double _radius = 6;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CustomPaint(
      painter: DashedBorderPainter(color: colors.outline, radius: _radius),
      child: Padding(
        padding: _padding,
        child: Text(
          AppLocalizations.of(context).statsSoFar,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(height: 1, color: colors.onSurfaceVariant),
        ),
      ),
    );
  }
}

/// Vocals and instrumental: one split bar and both counts.
class VocalsSplitCard extends StatelessWidget {
  const VocalsSplitCard({super.key, required this.library});

  final StatsLibrary library;

  /// `.split`: 14 high, radius 8, 3 between the parts; `.split-l` 10 below, 13 dp.
  static const double _barHeight = 14;
  static const double _barRadius = 8;
  static const double _partGap = 3;
  static const double _labelsGap = 10;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final vocals = library.vocalsCount;
    final instrumental = library.instrumentalCount;
    final total = vocals + instrumental;
    final muted = context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant);
    final bold = muted.copyWith(fontWeight: AppFontWeights.semiBoldPlus, color: colors.onSurface);
    Widget count(int value, String label) => Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$value', style: bold),
          TextSpan(text: ' $label'),
        ],
      ),
      style: muted,
    );
    return StatsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatsCardTitle(l10n.statsVocalsTitle, tag: library.isSoFar ? const _SoFarTag() : null),
          Semantics(
            label: l10n.statsVocalsSplit(vocals, instrumental),
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_barRadius),
                child: SizedBox(
                  height: _barHeight,
                  // stretch: a ColoredBox with no child takes the smallest height it may, so
                  // in a centred Row the parts were 0 high and the bar was not drawn (A01).
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (vocals > 0)
                        Expanded(
                          flex: vocals,
                          child: ColoredBox(color: colors.primary),
                        ),
                      if (vocals > 0 && instrumental > 0) const SizedBox(width: _partGap),
                      if (instrumental > 0 || total == 0)
                        Expanded(
                          flex: total == 0 ? 1 : instrumental,
                          child: ColoredBox(color: colors.outline),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: _labelsGap),
          ExcludeSemantics(
            // Wraps to two lines with large text instead of overflowing.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              children: [
                count(vocals, l10n.statsWithVocals),
                count(instrumental, l10n.statsInstrumental),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Top styles, Moods or Top languages sung: name and count, with a bar relative to the first.
class LabelCountsCard extends StatelessWidget {
  const LabelCountsCard({
    super.key,
    required this.title,
    required this.counts,
    required this.library,
  });

  final String title;
  final List<StatsLabelCount> counts;
  final StatsLibrary library;

  /// `.st-row`: 6 above and below, 12 between name and count, bar 4 high 2 below.
  static const double _rowPadding = 6;
  static const double _barHeight = 4;
  static const double _barGap = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final most = counts.isEmpty ? 1 : counts.first.songCount;
    return StatsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatsCardTitle(title, tag: library.isSoFar ? const _SoFarTag() : null),
          if (counts.isEmpty)
            Text(
              library.analysedCount == 0 ? l10n.statsNoneAnalysed : l10n.statsNoneDetected,
              style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
            ),
          for (final count in counts)
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: _rowPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            count.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Text(
                          '${count.songCount}',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontFeatures: AppFonts.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: _barGap),
                    StatsShareBar(fraction: count.songCount / most, height: _barHeight),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
