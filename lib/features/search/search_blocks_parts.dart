import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import 'search_block_words.dart';
import 'search_blocks.dart';

/// The picked blocks under Search's filter buttons (design tonal-search-query.js / .css).

/// Chip box sizes (design `.sq-block`, `.sq-op`): 32 high, with a taller
/// touch area around them.
/// The design gives blocks a 44 touch area (`.sq-block::after`); the app's rule is 48, so rows
/// of blocks sit 16 apart instead of 12, and 8 above the results instead of 6.
const double _blockTouchHeight = AppSizes.minTouchTarget;
const double _kindIconSize = 16;
const double _smallIconSize = 18;
const double _opMinWidth = 36;
const double _kindIconOpacity = 0.8;

/// The blocks with their "and" / "or" buttons and (2 or more) "Clear all", wrapping.
class SearchBlocksRow extends StatelessWidget {
  const SearchBlocksRow({
    super.key,
    required this.blocks,
    required this.onRemove,
    required this.onFlip,
    required this.onClear,
  });

  final List<SearchBlock> blocks;
  final ValueChanged<SearchBlockKey> onRemove;
  final ValueChanged<int> onFlip;
  final VoidCallback onClear;

  /// Whether "Clear all" still fits after the last block of a page [width] wide. If not it sits at
  /// the end of the sentence below, not alone on a line (design `placeClear`).
  static bool hasRoomForClear(BuildContext context, List<SearchBlock> blocks, double width) {
    final l10n = AppLocalizations.of(context);
    final rowWidth = width - 2 * AppSpacing.listSide;
    var right = 0.0;
    bool fitsAfter(double chipWidth) => right + _rowChipGap + chipWidth <= rowWidth;
    void place(double chipWidth) =>
        right = right == 0 || !fitsAfter(chipWidth) ? chipWidth : right + _rowChipGap + chipWidth;
    for (final (i, block) in blocks.indexed) {
      if (i > 0) place(_JoinButton.widthOf(context, l10n.searchJoin(block.join.name)));
      place(_BlockChip.widthOf(context, block.key).clamp(0, rowWidth));
    }
    return fitsAfter(SearchClearBlocksButton.widthOf(context));
  }

  @override
  Widget build(BuildContext context) {
    // 12 between rows of chips, 6 between chips; 12 above, 6 below (design `.sq-row`).
    const touchOverhang = (_blockTouchHeight - AppSizes.chipHeight) / 2;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        AppSpacing.md - touchOverhang,
        AppSpacing.listSide,
        0,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Wrap(
          spacing: _rowChipGap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (var i = 0; i < blocks.length; i++) ...[
              if (i > 0) _JoinButton(join: blocks[i].join, onTap: () => onFlip(i)),
              _BlockChip(blockKey: blocks[i].key, onTap: () => onRemove(blocks[i].key)),
            ],
            if (blocks.length >= 2 &&
                hasRoomForClear(context, blocks, constraints.maxWidth + 2 * AppSpacing.listSide))
              SearchClearBlocksButton(onTap: onClear),
          ],
        ),
      ),
    );
  }
}

const double _rowChipGap = 6;

double _textWidth(BuildContext context, String text, TextStyle? style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// A tap area [touchHeight] high around a 32 high chip.
class _ChipTouch extends StatelessWidget {
  const _ChipTouch({
    required this.touchHeight,
    required this.onTap,
    required this.decoration,
    required this.child,
    this.semanticsLabel,
    this.minWidth = 0,
    this.radius = AppRadii.chipRadius,
  });

  final double touchHeight;
  final VoidCallback onTap;
  final Decoration? decoration;
  final Widget child;
  final String? semanticsLabel;
  final double minWidth;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticsLabel,
    excludeSemantics: semanticsLabel != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: touchHeight,
        // widthFactor 1: inside the blocks' Wrap a plain Center would take the whole row width,
        // so every block stood on its own line (design review A04).
        child: Center(
          widthFactor: 1,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              excludeFromSemantics: true,
              borderRadius: radius,
              child: Ink(
                height: AppSizes.chipHeight,
                decoration: decoration,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: minWidth),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A block (design `.sq-block`): kind icon, name and ×; a tap takes it out.
class _BlockChip extends StatelessWidget {
  const _BlockChip({required this.blockKey, required this.onTap});

  final SearchBlockKey blockKey;
  final VoidCallback onTap;

  static const double _startPadding = 12;
  static const double _endPadding = 6;
  static const double _gap = 4;

  static double widthOf(BuildContext context, SearchBlockKey key) =>
      _startPadding +
      (_kindIconOf(key.kind) == null ? 0 : _kindIconSize + _gap) +
      _textWidth(
        context,
        AppLocalizations.of(context).searchBlockName(key),
        context.appText.filterChip,
      ) +
      _gap +
      _smallIconSize +
      _endPadding;

  static IconData? _kindIconOf(SearchBlockKind kind) => switch (kind) {
    SearchBlockKind.language => AppIcons.translate,
    SearchBlockKind.voice => AppIcons.mic,
    SearchBlockKind.mood => AppIcons.mood,
    SearchBlockKind.instrument => AppIcons.piano,
    SearchBlockKind.style => null,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final name = l10n.searchBlockName(blockKey);
    final iconColor = colors.onSecondaryContainer.withValues(alpha: _kindIconOpacity);
    final kindIcon = _kindIconOf(blockKey.kind);
    return _ChipTouch(
      touchHeight: _blockTouchHeight,
      onTap: onTap,
      semanticsLabel: l10n.searchRemoveBlock(name, l10n.searchBlockKindWord(blockKey.kind)),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: AppRadii.chipRadius,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: _startPadding, end: _endPadding),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (kindIcon != null) ...[
              Transform.translate(
                offset: const Offset(-2, 0),
                child: Icon(kindIcon, size: _kindIconSize, color: iconColor),
              ),
              const SizedBox(width: _gap),
            ],
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.appText.filterChip.copyWith(color: colors.onSecondaryContainer),
              ),
            ),
            const SizedBox(width: _gap),
            Icon(AppIcons.close, size: _smallIconSize, color: iconColor),
          ],
        ),
      ),
    );
  }
}

/// The round "and" / "or" between two blocks (design `.sq-op`); a tap flips it.
class _JoinButton extends StatelessWidget {
  const _JoinButton({required this.join, required this.onTap});

  final SearchJoin join;
  final VoidCallback onTap;

  static const double _letterSpacing = 0.36;
  static const double _borderWidth = 1;

  static TextStyle? _style(BuildContext context) => Theme.of(
    context,
  ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: _letterSpacing);

  static double widthOf(BuildContext context, String word) => math.max(
    _opMinWidth,
    _textWidth(context, word, _style(context)) + 2 * (AppSpacing.sm + _borderWidth),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return _ChipTouch(
      touchHeight: _blockTouchHeight,
      onTap: onTap,
      minWidth: _opMinWidth - 2 * _borderWidth,
      radius: AppRadii.pillRadius,
      semanticsLabel: l10n.searchJoinLabel(join.name),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.pillRadius,
        border: Border.all(color: colors.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Center(
          widthFactor: 1,
          child: Text(
            l10n.searchJoin(join.name),
            style: _style(context)?.copyWith(color: colors.primary),
          ),
        ),
      ),
    );
  }
}

/// "Clear all" at the end of the blocks or of their sentence (design `.sq-clear`).
class SearchClearBlocksButton extends StatelessWidget {
  const SearchClearBlocksButton({super.key, required this.onTap});

  final VoidCallback onTap;

  static const double _sidePadding = 6;

  static TextStyle _style(BuildContext context) =>
      context.appText.note.copyWith(fontWeight: FontWeight.w600);

  static double widthOf(BuildContext context) =>
      _textWidth(context, AppLocalizations.of(context).searchClearBlocks, _style(context)) +
      2 * _sidePadding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _ChipTouch(
      touchHeight: _blockTouchHeight,
      onTap: onTap,
      decoration: null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
        child: Center(
          widthFactor: 1,
          child: Text(
            AppLocalizations.of(context).searchClearBlocks,
            style: _style(context).copyWith(color: colors.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}
