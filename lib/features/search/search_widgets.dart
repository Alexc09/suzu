import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import 'search_engine.dart';

/// Opacity of the matched-letters highlight (`primary` at 20%, spec §4.9).
const double _highlightOpacity = 0.2;

/// [text] with the letters that match [query] highlighted.
class HighlightedText extends StatelessWidget {
  const HighlightedText({
    super.key,
    required this.text,
    required this.query,
    required this.style,
    this.maxLines = 1,
  });

  final String text;
  final String query;
  final TextStyle style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final highlight = style.copyWith(
      backgroundColor: context.colors.primary.withValues(
        alpha: _highlightOpacity,
      ),
    );
    final spans = <TextSpan>[];
    var at = 0;
    for (final (start, end) in matchRanges(text, query)) {
      if (start > at) spans.add(TextSpan(text: text.substring(at, start)));
      spans.add(TextSpan(text: text.substring(start, end), style: highlight));
      at = end;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// A result row: a leading cover or tile, a highlighted title, a muted line, and an optional
/// trailing text (a song's length). Not tappable when [onTap] is null.
class SearchResultRow extends StatelessWidget {
  const SearchResultRow({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.query,
    this.highlightsSubtitle = false,
    this.trailing,
    this.onTap,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final String query;
  final bool highlightsSubtitle;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.appText;
    final subtitleStyle = text.rowSubtitle.copyWith(
      color: colors.onSurfaceVariant,
    );
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.listSide,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HighlightedText(
                      text: title,
                      query: query,
                      maxLines: 2,
                      style: text.rowTitle.copyWith(color: colors.onSurface),
                    ),
                    if (highlightsSubtitle)
                      HighlightedText(
                        text: subtitle,
                        query: query,
                        style: subtitleStyle,
                      )
                    else
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: subtitleStyle,
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  trailing!,
                  style: text.rowTrailing.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A 52 tile with an icon or a letter; round for artists (spec §2 "Icon tile").
class SearchTile extends StatelessWidget {
  const SearchTile({
    super.key,
    this.icon,
    this.letter,
    this.isRound = false,
    this.isFilled = false,
  });

  final IconData? icon;
  final String? letter;
  final bool isRound;
  final bool isFilled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: AppSizes.rowCover,
      height: AppSizes.rowCover,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        shape: isRound ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isRound ? null : BorderRadius.circular(AppRadii.cover),
      ),
      child: letter != null
          ? ExcludeSemantics(
              child: Text(
                letter!,
                style: context.appText.cardTitle.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
            )
          : Icon(
              icon,
              fill: isFilled ? 1 : 0,
              color: colors.onSecondaryContainer,
            ),
    );
  }
}

/// A group heading with its count in a small pill, and "See all" / "Show less".
class SearchGroupHeader extends StatelessWidget {
  const SearchGroupHeader({
    super.key,
    required this.title,
    required this.count,
    required this.isExpanded,
    required this.onToggle,
  });

  final String title;
  final int count;
  final bool isExpanded;

  /// Null when everything already shows.
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.textSide,
        AppSpacing.md,
        AppSpacing.sm,
        0,
      ),
      child: Row(
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: colors.onSurface),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHigh,
              borderRadius: AppRadii.pillRadius,
            ),
            child: Text(
              '$count',
              style: context.appText.note.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          const Spacer(),
          if (onToggle != null)
            TextButton(
              onPressed: onToggle,
              child: Text(isExpanded ? l10n.searchShowLess : l10n.searchSeeAll),
            ),
        ],
      ),
    );
  }
}
