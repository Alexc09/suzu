import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pill_button.dart';
import 'search_block_words.dart';
import 'search_blocks.dart';

/// What Search shows above the results for building blocks and labels (design
/// tonal-search-query.js): the blocks' sentence, "Add to search:" while typing, the count chips
/// they share with Browse by, and the no-results box.

/// swap_horiz from Material Symbols Rounded; not in AppIcons yet (see the audit report).
const IconData _swapHoriz = IconData(0xe8d4, fontFamily: AppIcons.fontFamily);
const double _smallIconSize = 18;

/// "Songs that are J-pop or K-pop, and sung in Japanese · 12 songs" (design `.sq-say`), and with
/// one style, language, sound or instrument block "Open J-pop page ›".
class SearchBlocksSentence extends StatelessWidget {
  const SearchBlocksSentence({
    super.key,
    required this.blocks,
    required this.typed,
    required this.songCount,
    required this.onOpenPage,
  });

  final List<SearchBlock> blocks;
  final String typed;
  final int songCount;

  /// Opens the single block's label page; null hides the button.
  final VoidCallback? onOpenPage;

  static const double _pageButtonMinHeight = 44;
  static const double _pageButtonGap = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final body = Theme.of(context).textTheme.bodyMedium!.copyWith(color: colors.onSurface);
    final openPage = onOpenPage;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        AppSpacing.sm,
        AppSpacing.textSide,
        0,
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text.rich(
            TextSpan(
              style: body,
              children: [
                TextSpan(text: l10n.searchBlocksSentence(blocks, typed)),
                const TextSpan(text: ' '),
                TextSpan(
                  text: l10n.searchSentenceCount(songCount),
                  style: TextStyle(color: colors.onSurfaceVariant, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (openPage != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
              child: InkWell(
                onTap: openPage,
                borderRadius: AppRadii.pillRadius,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: _pageButtonMinHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.searchOpenLabelPage(l10n.searchBlockName(blocks.single.key)),
                          style: context.appText.note.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: _pageButtonGap),
                        Icon(AppIcons.chevronRight, size: _smallIconSize, color: colors.primary),
                      ],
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

/// "Add to search:" while typing (design `.sq-sugg`): chips like "J-pop · style · 121"; a tap
/// adds the label and clears the typed text.
class SearchSuggestions extends StatelessWidget {
  const SearchSuggestions({super.key, required this.offers, required this.onAdd});

  final List<SearchLabelOffer> offers;
  final ValueChanged<SearchBlockKey> onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.textSide,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xs - SearchCountChip.touchOverhang,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.searchAddToSearch,
            style: context.appText.note.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              height: 1,
            ),
          ),
          const SizedBox(height: AppSpacing.sm - SearchCountChip.touchOverhang),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm - 2 * SearchCountChip.touchOverhang,
            children: [
              for (final offer in offers)
                SearchCountChip(
                  label: l10n.searchBlockName(offer.key),
                  meta: l10n.searchSuggestionMeta(
                    l10n.searchBlockKindWord(offer.key.kind),
                    offer.songCount,
                  ),
                  semanticsLabel: l10n.searchSuggestionLabel(
                    l10n.searchBlockName(offer.key),
                    l10n.searchBlockKindWord(offer.key.kind),
                    offer.songCount,
                  ),
                  onTap: () => onAdd(offer.key),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A 40 high count chip (design `.ss-chip`): name and a count badge, or a muted "· kind · N"
/// ([meta]) for suggestions. Used by Browse by too.
class SearchCountChip extends StatelessWidget {
  const SearchCountChip({
    super.key,
    required this.label,
    required this.semanticsLabel,
    this.count,
    this.meta,
    this.onTap,
    this.onLongPress,
  });

  final String label;
  final String semanticsLabel;
  final int? count;
  final String? meta;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  static const double height = 40;
  static const double touchHeight = AppSizes.minTouchTarget;

  /// How far the touch area reaches past the chip, above and below.
  static const double touchOverhang = (touchHeight - height) / 2;
  static const double _startPadding = 14;
  static const double _endPaddingWithBadge = 8;
  static const double _endPaddingWithMeta = 12;
  static const double _badgePaddingX = 7;
  static const double _badgePaddingY = 3;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final count = this.count;
    final meta = this.meta;
    final caption = Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: colors.onSurfaceVariant, fontWeight: FontWeight.w600);
    // The chip is 40 high; its touch area is 48 (design `.ss-chip::after`, 4 above and below),
    // so callers lay chips out with no extra run spacing.
    return Semantics(
      button: onTap != null,
      label: semanticsLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox(
          height: touchHeight,
          child: Center(
            widthFactor: 1,
            child: Material(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(AppRadii.cover),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadii.cover),
                excludeFromSemantics: true,
                onTap: onTap,
                onLongPress: onLongPress,
                child: SizedBox(
                  height: height,
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: _startPadding,
                      end: meta != null ? _endPaddingWithMeta : _endPaddingWithBadge,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(label, style: context.appText.filterChip),
                        if (meta != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Text(meta, style: caption.copyWith(fontWeight: FontWeight.w400)),
                        ],
                        if (count != null) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: _badgePaddingX,
                              vertical: _badgePaddingY,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: AppRadii.chipRadius,
                            ),
                            child: Text('$count', style: caption.copyWith(height: 1)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// No songs pass the blocks (design `emptyHTML`): "No songs match J-pop and Japanese", a hint,
/// "Switch to or" (when the last join is "and") and "Clear all".
class SearchBlocksNoResults extends StatelessWidget {
  const SearchBlocksNoResults({
    super.key,
    required this.blocks,
    required this.typed,
    required this.onSwitchToOr,
    required this.onClear,
  });

  final List<SearchBlock> blocks;
  final String typed;
  final ValueChanged<int> onSwitchToOr;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final short = l10n.searchBlocksShort(blocks);
    final canSwitch = blocks.length > 1 && blocks.last.join == SearchJoin.and;
    return SearchEmptyState(
      title: typed.isEmpty
          ? l10n.searchBlocksNoMatch(short)
          : l10n.searchBlocksNoMatchWithText(short, typed),
      message: blocks.length > 1
          ? l10n.searchBlocksNoMatchHintMany
          : l10n.searchBlocksNoMatchHintOne,
      actions: [
        if (canSwitch)
          PillButton(
            label: l10n.searchSwitchToOr,
            icon: _swapHoriz,
            style: PillButtonStyle.tonal,
            onPressed: () => onSwitchToOr(blocks.length - 1),
          ),
        PillButton(
          label: l10n.searchClearBlocks,
          style: PillButtonStyle.outline,
          onPressed: onClear,
        ),
      ],
    );
  }
}

/// Search's no-results box (design `.ss-empty`): icon 40, 40 above, 28 at the sides, 16 below,
/// 16 between the message and the buttons. The shared [EmptyState] has fixed paddings, so
/// Search draws its own with the same parts.
class SearchEmptyState extends StatelessWidget {
  const SearchEmptyState({
    super.key,
    required this.title,
    required this.message,
    required this.actions,
  });

  final String title;
  final String message;
  final List<Widget> actions;

  static const double _iconSize = 40;
  static const double _top = 40;
  static const double _side = 28;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(_side, _top, _side, AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.searchOff, size: _iconSize, color: colors.primary),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: context.appText.emptyStateTitle.copyWith(color: colors.onSurface),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}
