import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/playing_indicator.dart';
import '../../core/widgets/row_highlight.dart';
import '../../core/widgets/whole_words.dart';

/// Opacity of the matched-letters highlight (`primary` at 20%, spec §4.9).
const double _highlightOpacity = 0.2;

/// [text] with the matched letters highlighted.
class HighlightedText extends StatelessWidget {
  const HighlightedText({
    super.key,
    required this.text,
    required this.ranges,
    required this.style,
    this.maxLines = 1,
  });

  final String text;

  /// Sorted, non-overlapping `(start, end)` UTF-16 ranges of [text] to highlight.
  final List<(int, int)> ranges;
  final TextStyle style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final highlight = style.copyWith(
      backgroundColor: context.colors.primary.withValues(alpha: _highlightOpacity),
    );
    final spans = <TextSpan>[];
    var at = 0;
    for (final (start, end) in ranges) {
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

/// A result row: a leading cover or tile, a highlighted title, a muted line (highlighted too
/// when it holds matched words), an optional trailing text (a song's length) or icon, and an
/// optional ⋮ button (songs). Not tappable when [onTap] is null.
class SearchResultRow extends StatelessWidget {
  const SearchResultRow({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    this.titleRanges = const [],
    this.subtitleRanges = const [],
    this.isTitleItalic = false,
    this.trailing,
    this.trailingIcon,
    this.isNowPlaying = false,
    this.isPlaying = false,
    this.subtitleIsMuted = false,
    this.onTap,
    this.onMore,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final List<(int, int)> titleRanges;
  final List<(int, int)> subtitleRanges;

  /// Lyric lines show in italics (design `.ss-line`).
  final bool isTitleItalic;
  final String? trailing;
  final IconData? trailingIcon;

  /// The song that plays now: the title in `primary` (650) and the playing bars instead of
  /// [trailing] (design `.row.now`).
  final bool isNowPlaying;

  /// The current song is playing (not paused): the bars move.
  final bool isPlaying;

  /// "Unknown artist" (design `.ss-unk`): the second line in italics.
  final bool subtitleIsMuted;
  final VoidCallback? onTap;

  /// Opens the song menu, anchored to [rowContext] (the whole row). Null hides the ⋮ button.
  final void Function(BuildContext rowContext)? onMore;

  @override
  Widget build(BuildContext context) {
    final more = onMore;
    // The ⋮ lies inside the pressed area, so the highlight covers the whole width, as in
    // [SongRow].
    return Semantics(
      button: onTap == null ? null : true,
      child: InkWell(
        onTap: onTap,
        overlayColor: WidgetStatePropertyAll(rowHighlightOf(context)),
        child: more == null
            ? _buildRow(context)
            : Builder(
                builder: (rowContext) => Row(
                  children: [
                    Expanded(child: _buildRow(context)),
                    // 4 between the row and ⋮ (design `.row-wrap > .row` padding-right).
                    const SizedBox(width: AppSpacing.xs),
                    IconButton(
                      onPressed: () => more(rowContext),
                      tooltip: AppLocalizations.of(context).songMoreFor(title),
                      icon: Icon(AppIcons.moreVert, color: context.colors.onSurfaceVariant),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildRow(BuildContext context) {
    final colors = context.colors;
    final text = context.appText;
    final subtitleStyle = text.rowSubtitle.copyWith(
      color: colors.onSurfaceVariant,
      fontStyle: subtitleIsMuted ? FontStyle.italic : null,
    );
    final l10n = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: AppSpacing.listSide,
          end: onMore == null ? AppSpacing.listSide : 0,
          top: AppSpacing.sm,
          bottom: AppSpacing.sm,
        ),
        child: Row(
          children: [
            leading,
            const SizedBox(width: searchRowGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  HighlightedText(
                    text: title,
                    ranges: titleRanges,
                    maxLines: 2,
                    style: text.rowTitle.copyWith(
                      color: isNowPlaying ? colors.primary : colors.onSurface,
                      fontWeight: isNowPlaying ? AppFontWeights.semiBoldPlus : null,
                      fontStyle: isTitleItalic ? FontStyle.italic : null,
                    ),
                  ),
                  const SizedBox(height: _subtitleGap),
                  HighlightedText(
                    text: subtitle,
                    ranges: subtitleRanges,
                    maxLines: MediaQuery.textScalerOf(context).scale(1) > 1 ? 2 : 1,
                    style: subtitleStyle,
                  ),
                ],
              ),
            ),
            if (isNowPlaying) ...[
              const SizedBox(width: searchRowGap),
              Semantics(
                label: l10n.songNowPlaying,
                child: PlayingIndicator(color: colors.primary, isAnimating: isPlaying),
              ),
            ] else if (trailing != null) ...[
              const SizedBox(width: searchRowGap),
              Text(trailing!, style: text.rowTrailing.copyWith(color: colors.onSurfaceVariant)),
            ],
            if (trailingIcon != null) ...[
              const SizedBox(width: searchRowGap),
              Icon(trailingIcon, color: colors.onSurfaceVariant),
            ],
          ],
        ),
      ),
    );
  }
}

/// The gap between a row's parts (design `.row` gap).
const double searchRowGap = 14;
const double _subtitleGap = 1;

/// A 52 tile with an icon or a letter; round for artists (spec §2 "Icon tile").
class SearchTile extends StatelessWidget {
  const SearchTile({
    super.key,
    this.icon,
    this.letter,
    this.isRound = false,
    this.isFilled = false,
    this.isPrimary = false,
  });

  final IconData? icon;
  final String? letter;
  final bool isRound;
  final bool isFilled;

  /// Favourites (design `.ss-fav`): `primary` background, `onPrimary` icon.
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final background = isPrimary ? colors.primary : colors.secondaryContainer;
    final foreground = isPrimary ? colors.onPrimary : colors.onSecondaryContainer;
    return Container(
      width: AppSizes.rowCover,
      height: AppSizes.rowCover,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        shape: isRound ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isRound ? null : BorderRadius.circular(AppRadii.cover),
      ),
      child: letter != null
          ? ExcludeSemantics(
              child: Text(
                letter!,
                // Figtree 700 20/1 (design `.icon-tile` letter).
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(color: foreground, height: 1),
              ),
            )
          : Icon(icon, fill: isFilled ? 1 : 0, color: foreground),
    );
  }
}

/// A heading of Search (design `.ss-head`): 48 high with 8 above, the title in 17/700, an
/// optional count pill, and an optional button at the end ("See all", "Clear").
class SearchSectionHeader extends StatelessWidget {
  const SearchSectionHeader({super.key, required this.title, this.count, this.action});

  final String title;
  final int? count;
  final Widget? action;

  static const double minHeight = AppSizes.minTouchTarget;
  static const double _pillPaddingX = 7;
  static const double _pillPaddingY = 4;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.textSide,
        AppSpacing.sm,
        AppSpacing.sm,
        0,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: minHeight - AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Semantics(
                      container: true,
                      header: true,
                      child: WholeWords(
                        child: Text(
                          title,
                          style: textTheme.titleMedium?.copyWith(color: colors.onSurface),
                        ),
                      ),
                    ),
                  ),
                  if (count != null) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: _pillPaddingX,
                        vertical: _pillPaddingY,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainer,
                        borderRadius: AppRadii.pillRadius,
                      ),
                      child: Text(
                        '${count!}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                          height: 1,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

/// "See all", "Show less", "Clear" in a heading (design `.ss-see`): 14 at the sides.
class SearchHeaderButton extends StatelessWidget {
  const SearchHeaderButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  static const double _sidePadding = 14;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: _sidePadding)),
    child: Text(label),
  );
}

/// A result group heading with its count (none while the count is not known yet), and
/// "See all" / "Show less".
class SearchGroupHeader extends StatelessWidget {
  const SearchGroupHeader({
    super.key,
    required this.title,
    this.count,
    required this.isExpanded,
    required this.onToggle,
  });

  final String title;
  final int? count;
  final bool isExpanded;

  /// Null when everything already shows.
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final toggle = onToggle;
    return SearchSectionHeader(
      title: title,
      count: count,
      action: toggle == null
          ? null
          : SearchHeaderButton(
              label: isExpanded ? l10n.searchShowLess : l10n.searchSeeAll,
              onPressed: toggle,
            ),
    );
  }
}
