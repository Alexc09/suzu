import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/min_touch_target.dart';
import '../../core/widgets/whole_words.dart';
import 'search_block_words.dart';
import 'search_blocks.dart';

/// The picked blocks under Search's filter buttons (design tonal-search-query.js / .css).

/// Chip sizes (design `.sq-block`, `.sq-op`): 32 high, or more for large text. Their touch areas reach into the space
/// around them ([MinTouchTarget]), so rows sit 12 apart as drawn.
const double _kindIconSize = 16;
const double _smallIconSize = 18;
const double _opMinWidth = 36;
const double _kindIconOpacity = 0.8;

/// The kind icon stands 2 closer to the chip's edge (`.sq-kind` margin-left).
const double _kindIconPull = 2;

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
    return MinTouchTargetArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.listSide,
          AppSpacing.md,
          AppSpacing.listSide,
          _rowBottom,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: _rowChipGap,
            runSpacing: AppSpacing.md,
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
      ),
    );
  }
}

const double _rowChipGap = 6;
const double _rowBottom = 6;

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

/// A 32 high chip that takes taps in the space around it too.
class _ChipTouch extends StatelessWidget {
  const _ChipTouch({
    required this.onTap,
    required this.decoration,
    required this.child,
    this.semanticsLabel,
    this.minWidth = 0,
    this.radius = AppRadii.chipRadius,
  });

  final VoidCallback onTap;
  final Decoration? decoration;
  final Widget child;
  final String? semanticsLabel;
  final double minWidth;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) => MinTouchTarget(
    child: Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: semanticsLabel != null,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          excludeFromSemantics: true,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
            child: Ink(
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
      (_kindIconOf(key.kind) == null ? 0 : _kindIconSize - _kindIconPull + _gap) +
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
      onTap: onTap,
      semanticsLabel: l10n.searchRemoveBlock(name, l10n.searchBlockKindWord(blockKey.kind)),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: AppRadii.chipRadius,
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: _startPadding - (kindIcon == null ? 0 : _kindIconPull),
          end: _endPadding,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (kindIcon != null) ...[
              Icon(kindIcon, size: _kindIconSize, color: iconColor),
              const SizedBox(width: _gap),
            ],
            Flexible(
              child: WholeWords(
                child: Text(
                  name,
                  style: context.appText.filterChip.copyWith(color: colors.onSecondaryContainer),
                ),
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
          heightFactor: 1,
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
      onTap: onTap,
      decoration: null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            AppLocalizations.of(context).searchClearBlocks,
            style: _style(context).copyWith(color: colors.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}
